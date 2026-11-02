import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:gs_storage/gs_storage.dart';
import 'package:http/http.dart' as http;

class GsFirebaseAuthException implements Exception {
  const GsFirebaseAuthException(this.code, this.message);
  final String code;
  final String message;

  @override
  String toString() => message;
}

class GsCloudAccountSession {
  const GsCloudAccountSession({
    required this.uid,
    required this.email,
    required this.idToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.lastVerifiedAt,
  });

  final String uid;
  final String email;
  final String idToken;
  final String refreshToken;
  final DateTime expiresAt;
  final DateTime lastVerifiedAt;

  bool isTokenFresh(DateTime now) =>
      now.isBefore(expiresAt.subtract(const Duration(minutes: 2)));

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'idToken': idToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt.toIso8601String(),
        'lastVerifiedAt': lastVerifiedAt.toIso8601String(),
      };

  factory GsCloudAccountSession.fromJson(Map<String, dynamic> json) =>
      GsCloudAccountSession(
        uid: (json['uid'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        idToken: (json['idToken'] as String?) ?? '',
        refreshToken: (json['refreshToken'] as String?) ?? '',
        expiresAt: DateTime.tryParse((json['expiresAt'] as String?) ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        lastVerifiedAt:
            DateTime.tryParse((json['lastVerifiedAt'] as String?) ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0),
      );
}

/// First-party Firebase Authentication client for project `geesackey-2` (`godsway-sackey`).
///
/// - Persists auth session inside the app's own isolated [GsOfflineDatabase] IndexedDB
///   (immune to Safari ITP third-party cookie restrictions and strictly isolated per PWA).
/// - Never blocks offline local work: when offline beyond [offlineGracePeriod], cloud sync
///   is locked until re-authenticated online while local records remain 100% intact.
class GsFirebaseAuthClient extends ChangeNotifier {
  GsFirebaseAuthClient({
    required this.appId,
    GsOfflineDatabase? database,
    http.Client? httpClient,
    String? webApiKey,
    this.offlineGracePeriod = const Duration(days: 14),
    DateTime Function()? clock,
  })  : _database = database,
        _http = httpClient ?? http.Client(),
        _webApiKey = (webApiKey ??
                const String.fromEnvironment('FIREBASE_WEB_API_KEY',
                    defaultValue: defaultApiKey))
            .trim(),
        _clock = clock ?? DateTime.now;

  static const String projectId = 'geesackey-2';
  static const String authDomain = 'geesackey-2.firebaseapp.com';
  static const String defaultApiKey = 'AIzaSyDA92NGmCKygf_W0F9ZACjCwMduIz5ivgQ';
  static const String _sessionCollection = '__cloud_auth__';
  static const String _sessionRecordId = 'firebase_session';

  final String appId;
  final GsOfflineDatabase? _database;
  final http.Client _http;
  final String _webApiKey;
  final Duration offlineGracePeriod;
  final DateTime Function() _clock;

  GsCloudAccountSession? _session;
  bool _isBusy = false;
  String? _lastError;

  GsCloudAccountSession? get session => _session;
  bool get isConfigured => _webApiKey.isNotEmpty;
  bool get isSignedIn => _session != null && _session!.uid.isNotEmpty;
  bool get isBusy => _isBusy;
  String? get lastError => _lastError;

  bool get isSyncGraceExpired {
    final s = _session;
    if (s == null) return false;
    return _clock().difference(s.lastVerifiedAt) > offlineGracePeriod;
  }

  Future<void> initialize() async {
    final db = _database;
    if (db == null) return;
    final stored = await db.getRecord(_sessionCollection, _sessionRecordId);
    if (stored != null && (stored.data['uid'] as String? ?? '').isNotEmpty) {
      _session = GsCloudAccountSession.fromJson(stored.data);
      notifyListeners();
    }
  }

  Future<GsCloudAccountSession> signInWithEmailPassword({
    required String email,
    required String password,
  }) =>
      _authenticatePasswordEndpoint(
        endpoint: 'accounts:signInWithPassword',
        email: email,
        password: password,
      );

  Future<GsCloudAccountSession> createAccountWithEmailPassword({
    required String email,
    required String password,
  }) =>
      _authenticatePasswordEndpoint(
        endpoint: 'accounts:signUp',
        email: email,
        password: password,
      );

  Future<void> sendPasswordResetEmail(String email) async {
    _ensureConfigured();
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw const GsFirebaseAuthException(
        'INVALID_EMAIL',
        'Please enter a valid email address.',
      );
    }
    _setBusy(true);
    try {
      final uri = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=$_webApiKey',
      );
      final resp = await _http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'requestType': 'PASSWORD_RESET',
              'email': cleanEmail,
            }),
          )
          .timeout(const Duration(seconds: 10));
      final body = _decodeJson(resp.body);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        final code = _extractFirebaseError(body);
        throw GsFirebaseAuthException(code, _friendlyFirebaseMessage(code));
      }
      _lastError = null;
    } finally {
      _setBusy(false);
    }
  }

  /// Returns a valid Firebase ID token for `gs-api` Bearer calls, refreshing if expired.
  /// Returns `null` if signed out, grace period expired, or offline with an expired token.
  Future<String?> getValidIdToken() async {
    final current = _session;
    if (current == null) return null;
    if (isSyncGraceExpired) {
      _lastError =
          'Offline cloud session grace period expired. Sign in again online to resume cloud sync.';
      notifyListeners();
      return null;
    }
    if (current.isTokenFresh(_clock())) {
      return current.idToken;
    }
    if (!isConfigured || current.refreshToken.isEmpty) return null;

    try {
      final uri = Uri.parse(
        'https://securetoken.googleapis.com/v1/token?key=$_webApiKey',
      );
      final resp = await _http
          .post(
            uri,
            headers: const {'Content-Type': 'application/x-www-form-urlencoded'},
            body:
                'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(current.refreshToken)}',
          )
          .timeout(const Duration(seconds: 10));
      final data = _decodeJson(resp.body);
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final now = _clock();
        final expiresInSec =
            int.tryParse((data['expires_in'] ?? '3600').toString()) ?? 3600;
        final refreshed = GsCloudAccountSession(
          uid: (data['user_id'] as String?) ?? current.uid,
          email: current.email,
          idToken: (data['id_token'] as String?) ?? '',
          refreshToken:
              (data['refresh_token'] as String?) ?? current.refreshToken,
          expiresAt: now.add(Duration(seconds: expiresInSec)),
          lastVerifiedAt: now,
        );
        await _persistSession(refreshed);
        return refreshed.idToken;
      }
      final errCode = _extractFirebaseError(data);
      if (errCode == 'TOKEN_EXPIRED' ||
          errCode == 'USER_DISABLED' ||
          errCode == 'USER_NOT_FOUND') {
        await signOut();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Clears ONLY the cloud authentication session token while preserving all local offline data.
  Future<void> signOut() async {
    _session = null;
    _lastError = null;
    final db = _database;
    if (db != null) {
      await db.deleteRecord(_sessionCollection, _sessionRecordId);
    }
    notifyListeners();
  }

  Future<GsCloudAccountSession> _authenticatePasswordEndpoint({
    required String endpoint,
    required String email,
    required String password,
  }) async {
    _ensureConfigured();
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw const GsFirebaseAuthException(
        'INVALID_EMAIL',
        'Please enter a valid email address.',
      );
    }
    if (password.length < 8) {
      throw const GsFirebaseAuthException(
        'WEAK_PASSWORD',
        'Password must be at least 8 characters.',
      );
    }
    _setBusy(true);
    try {
      final uri = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/$endpoint?key=$_webApiKey',
      );
      final resp = await _http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': cleanEmail,
              'password': password,
              'returnSecureToken': true,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = _decodeJson(resp.body);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        final code = _extractFirebaseError(data);
        final msg = _friendlyFirebaseMessage(code);
        _lastError = msg;
        throw GsFirebaseAuthException(code, msg);
      }
      final now = _clock();
      final expiresInSec =
          int.tryParse((data['expiresIn'] ?? '3600').toString()) ?? 3600;
      final session = GsCloudAccountSession(
        uid: (data['localId'] as String?) ?? '',
        email: (data['email'] as String?) ?? cleanEmail,
        idToken: (data['idToken'] as String?) ?? '',
        refreshToken: (data['refreshToken'] as String?) ?? '',
        expiresAt: now.add(Duration(seconds: expiresInSec)),
        lastVerifiedAt: now,
      );
      _lastError = null;
      await _persistSession(session);
      return session;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _persistSession(GsCloudAccountSession session) async {
    _session = session;
    final db = _database;
    if (db != null) {
      await db.putRecord(
        collection: _sessionCollection,
        id: _sessionRecordId,
        data: session.toJson(),
      );
    }
    notifyListeners();
  }

  void _ensureConfigured() {
    if (!isConfigured) {
      throw const GsFirebaseAuthException(
        'NOT_CONFIGURED',
        'Cloud account sign-in is not configured in this local build. Offline local storage remains active.',
      );
    }
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }

  static Map<String, dynamic> _decodeJson(String raw) {
    if (raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return const {};
  }

  static String _extractFirebaseError(Map<String, dynamic> body) {
    final err = body['error'];
    if (err is Map) {
      final rawMsg = (err['message'] ?? 'AUTH_FAILED').toString();
      return rawMsg.split(' ').first.trim();
    }
    return 'AUTH_FAILED';
  }

  static String _friendlyFirebaseMessage(String code) {
    switch (code) {
      case 'INVALID_LOGIN_CREDENTIALS':
      case 'INVALID_PASSWORD':
      case 'EMAIL_NOT_FOUND':
        return 'Incorrect email address or password.';
      case 'EMAIL_EXISTS':
        return 'An account with this email already exists. Please sign in instead.';
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return 'Too many sign-in attempts. Please wait a few minutes and try again.';
      case 'USER_DISABLED':
        return 'This account has been disabled.';
      case 'WEAK_PASSWORD':
      case 'WEAK_PASSWORD:':
        return 'Please choose a stronger password (at least 8 characters).';
      default:
        return 'Cloud authentication error ($code). Your local data remains safe offline.';
    }
  }
}
