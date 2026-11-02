import 'dart:convert';

import 'package:http/http.dart' as http;

/// Public Firebase *app registration* for the standalone myHealth web app.
/// This is NOT an administrator key and conveys no clinical-data permission.
/// Its REST sign-in is mediated through the HealthOS Cloudflare identity API.
class MyHealthFirebaseConfig {
  static const projectId = 'geesackey-2';
  static const appName = 'myhealth';
  static const appId = '1:645992045384:web:96a09c800778cdaf78f17d';
  static const apiKey = 'AIzaSyDA92NGmCKygf_W0F9ZACjCwMduIz5ivgQ';
  static const authDomain = 'geesackey-2.firebaseapp.com';
  static const storageBucket = 'geesackey-2.firebasestorage.app';
  static const messagingSenderId = '645992045384';

  /// Set with --dart-define=HEALTHOS_API_ORIGIN=... for the chosen stage.
  /// Empty by default: offline myHealth must never depend on a network.
  static const controlPlaneOrigin =
      String.fromEnvironment('HEALTHOS_API_ORIGIN', defaultValue: '');
}

/// Identity only. This is NOT a myHealth vault account, medical-record key,
/// permission to read an EMR, or a patient ↔ facility pairing.
class MyHealthFirebaseIdentity {
  const MyHealthFirebaseIdentity({
    required this.uid,
    required this.email,
    required this.expiresAt,
  });

  final String uid;
  final String email;
  final DateTime expiresAt;
}

/// Optional online account authentication for myHealth.
///
/// Never modifies, locks or uploads the existing offline patient vault.
/// ID tokens are kept in memory only and are rechecked by the Worker; Firebase
/// refresh tokens and passwords are never written to storage.
class MyHealthFirebaseIdentityService {
  MyHealthFirebaseIdentityService({
    String apiOrigin = MyHealthFirebaseConfig.controlPlaneOrigin,
    http.Client? client,
  })  : _origin = apiOrigin.trim().replaceAll(RegExp(r'/$'), ''),
        _client = client ?? http.Client(),
        _ownsClient = client == null;

  final String _origin;
  final http.Client _client;
  final bool _ownsClient;
  MyHealthFirebaseIdentity? _identity;

  bool get isConfigured {
    final uri = Uri.tryParse(_origin);
    return uri != null &&
        uri.hasAuthority &&
        (uri.scheme == 'https' ||
            (uri.scheme == 'http' &&
                (uri.host == 'localhost' || uri.host == '127.0.0.1')));
  }

  MyHealthFirebaseIdentity? get verifiedIdentity {
    if (_identity != null && !_identity!.expiresAt.isAfter(DateTime.now().toUtc())) {
      disconnect();
    }
    return _identity;
  }

  Uri _url(String path) {
    if (!isConfigured) {
      throw StateError('HealthOS online identity is not configured in this myHealth build.');
    }
    return Uri.parse('$_origin$path');
  }

  Map<String, dynamic> _decode(http.Response response, {required String failure}) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      // Do not include response bodies, ID tokens or credentials in errors.
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw StateError('$failure: sign in and verify your email.');
      }
      throw StateError('$failure (HTTP ${response.statusCode}).');
    }
    final value = jsonDecode(response.body);
    if (value is! Map<String, dynamic>) {
      throw StateError('Invalid response from HealthOS identity service.');
    }
    return value;
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body,
      {String? bearer}) async {
    final response = await _client.post(
      _url(path),
      headers: {
        'content-type': 'application/json',
        if (bearer != null) 'authorization': 'Bearer $bearer',
      },
      body: jsonEncode(body),
    );
    return _decode(response, failure: 'Email verification action was unsuccessful');
  }

  Future<MyHealthFirebaseIdentity> signIn({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw ArgumentError('Enter your account email and password.');
    }
    disconnect();
    final signedIn = await _post('/v1/firebase/sign-in', {
      'email': email.trim(),
      'password': password,
    });
    final token = signedIn['id_token'];
    final expiry = int.tryParse(signedIn['expires_in']?.toString() ?? '');
    if (token is! String || token.isEmpty || expiry == null || expiry <= 0) {
      throw StateError('Did not return a valid identity session.');
    }
    final response = await _client.get(
      _url('/v1/firebase/identity'),
      headers: {'authorization': 'Bearer $token'},
    );
    // The Cloudflare Worker checks RS256 signature, project,
    // issuer, expiration and email_verified before returning an identity.
    final verified = _decode(response, failure: 'Email verification is required');
    if (verified['project_id'] != MyHealthFirebaseConfig.projectId ||
        verified['email_verified'] != true ||
        verified['uid'] is! String ||
        (verified['uid'] as String).isEmpty) {
      throw StateError('Could not verify this identity.');
    }
    final identity = MyHealthFirebaseIdentity(
      uid: verified['uid'] as String,
      email: (verified['email'] as String?) ?? email.trim(),
      expiresAt: DateTime.now().toUtc().add(Duration(seconds: expiry)),
    );
    _identity = identity;
    return identity;
  }

  Future<void> register({
    required String email,
    required String password,
  }) async {
    disconnect();
    final result = await _post('/v1/firebase/register', {
      'email': email.trim(),
      'password': password,
    });
    final token = result['id_token'];
    if (token is! String || token.isEmpty) {
      throw StateError('Account was created without a verification session.');
    }
    await _post('/v1/firebase/send-verification', const {}, bearer: token);
    // The unverified registration is never stored or linked to patient data.
  }

  Future<void> sendPasswordReset(String email) async {
    if (!email.contains('@')) throw ArgumentError('Enter an email address first.');
    await _post('/v1/firebase/reset-password', {'email': email.trim()});
  }

  void disconnect() {
    _identity = null;
  }

  void dispose() {
    disconnect();
    if (_ownsClient) _client.close();
  }
}
