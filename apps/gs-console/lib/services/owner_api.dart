import 'dart:convert';
import 'package:http/http.dart' as http;
import '../browser.dart';

class OwnerException implements Exception {
  const OwnerException(this.message, [this.status]);
  final String message;
  final int? status;
  @override
  String toString() => message;
}

/// Official Firebase Authentication configuration for project `godsway-sackey` (`geesackey-2`).
/// Used strictly for Email/Password Authentication across all portfolio apps (no Firebase Hosting).
class GsFirebaseAuthConfig {
  GsFirebaseAuthConfig._();

  static const String projectName = 'godsway-sackey';
  static const String projectId = 'geesackey-2';
  static const String projectNumber = '645992045384';
  static const String authDomain = 'geesackey-2.firebaseapp.com';
  static const String webApiKey = String.fromEnvironment(
    'FIREBASE_WEB_API_KEY',
    defaultValue: 'AIzaSyDA92NGmCKygf_W0F9ZACjCwMduIz5ivgQ',
  );

  static const Map<String, String> appIds = {
    'gs-console': '1:645992045384:web:74c624f57a5450f178f17d',
    'healthos': '1:645992045384:web:957117858fb4e54178f17d',
    'myhealth': '1:645992045384:web:96a09c800778cdaf78f17d',
    'emr': '1:645992045384:web:eb0a02713489610178f17d',
    'store': '1:645992045384:web:a886a17a11db153678f17d',
    'church': '1:645992045384:web:fab120d08ad9733778f17d',
    'qualicode': '1:645992045384:web:eecf7fc4e57088bd78f17d',
    'extract': '1:645992045384:web:2296fa8f37f5b21578f17d',
    'wealth': '1:645992045384:web:c97d20c3b8e5d51578f17d',
  };
}

class OwnerApi {
  OwnerApi({http.Client? client, String? origin})
      : _client = client ?? http.Client(),
        origin = origin ??
            const String.fromEnvironment(
              'HEALTHOS_API_ORIGIN',
              defaultValue: 'http://127.0.0.1:8787',
            );

  final http.Client _client;
  final String origin;
  String? token;
  String? authenticatedEmail;
  String? authenticatedUid;

  Uri _uri(String path) => Uri.parse('$origin/v1$path');

  Future<Map<String, dynamic>> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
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
      throw OwnerException(
        (data['error'] as Map?)?['code']?.toString() ??
            'request_failed_${response.statusCode}',
        response.statusCode,
      );
    }
    return data;
  }

  /// Signs in using Email & Password against `/firebase/sign-in` or directly
  /// against Firebase Identity Toolkit (`geesackey-2` Email/Password provider).
  Future<bool> signInEmail(String email, String password) async {
    final cleanEmail = email.trim();
    try {
      final result = await request(
        '/firebase/sign-in',
        method: 'POST',
        body: {'email': cleanEmail, 'password': password},
      );
      final idToken = result['id_token']?.toString();
      if (idToken != null && idToken.isNotEmpty) {
        token = idToken;
        authenticatedEmail = cleanEmail;
        authenticatedUid = result['local_id']?.toString();
        browserSessionSet('healthos_owner_token', idToken);
        browserSessionSet('healthos_owner_email', cleanEmail);
        return true;
      }
    } catch (_) {
      // Fall back to direct Firebase Identity Toolkit REST API for project geesackey-2
    }

    final uri = Uri.parse(
      'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${GsFirebaseAuthConfig.webApiKey}',
    );
    final req = http.Request('POST', uri)
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode({
        'email': cleanEmail,
        'password': password,
        'returnSecureToken': true,
      });
    final resp = await _client.send(req);
    final text = await resp.stream.bytesToString();
    Map<String, dynamic> data = {};
    if (text.isNotEmpty) {
      try {
        data = Map<String, dynamic>.from(jsonDecode(text) as Map);
      } catch (_) {}
    }
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      final errMsg = (data['error'] as Map?)?['message']?.toString() ??
          'firebase_auth_failed_${resp.statusCode}';
      throw OwnerException(errMsg, resp.statusCode);
    }
    final idToken = data['idToken']?.toString();
    if (idToken == null || idToken.isEmpty) {
      throw const OwnerException('Sign-in service did not return an ID token.');
    }
    token = idToken;
    authenticatedEmail = data['email']?.toString() ?? cleanEmail;
    authenticatedUid = data['localId']?.toString();
    browserSessionSet('healthos_owner_token', idToken);
    browserSessionSet('healthos_owner_email', authenticatedEmail!);
    return true;
  }

  /// Sends a password reset email via Firebase Identity Toolkit (`geesackey-2`).
  Future<void> requestPasswordReset(String email) async {
    final cleanEmail = email.trim();
    try {
      await request(
        '/firebase/reset-password',
        method: 'POST',
        body: {'email': cleanEmail},
      );
      return;
    } catch (_) {
      // Fall back to direct Firebase Identity Toolkit OOB password reset
    }

    final uri = Uri.parse(
      'https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=${GsFirebaseAuthConfig.webApiKey}',
    );
    final req = http.Request('POST', uri)
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode({
        'requestType': 'PASSWORD_RESET',
        'email': cleanEmail,
      });
    final resp = await _client.send(req);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw OwnerException('password_reset_failed_${resp.statusCode}', resp.statusCode);
    }
  }

  Future<bool> restoreOrExchange() async {
    token = browserSessionGet('healthos_owner_token');
    authenticatedEmail = browserSessionGet('healthos_owner_email');
    return token != null && token!.isNotEmpty;
  }

  void signOut() {
    token = null;
    authenticatedEmail = null;
    authenticatedUid = null;
    browserSessionRemove('healthos_owner_token');
    browserSessionRemove('healthos_owner_email');
  }
}
