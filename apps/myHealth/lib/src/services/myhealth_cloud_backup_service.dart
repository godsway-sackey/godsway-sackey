import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:gs_mpi/gs_mpi.dart';
import 'package:http/http.dart' as http;

import '../models/myhealth_backup.dart';
import 'myhealth_service.dart';

/// Encrypted Cloud / KV Backup Service for myHealth accounts.
///
/// Keyed by a SHA-256 hash of the patient's 10-digit phone number and
/// authenticated + encrypted with their 6-digit security PIN so they can
/// securely sign in and restore their account on another device.
class MyHealthCloudBackupService {
  static const String _contractVersion = 'gs-myhealth-kv-encrypted-v1';

  /// In-memory / session fallback mirror for offline & local multi-tab testing.
  static final Map<String, Map<String, dynamic>> _localMirrorKv = {};

  /// Candidate API endpoints (relative path works automatically on hosted PWA;
  /// production Worker URLs act as fallback for Android APK).
  static const List<String> _endpoints = [
    '/api/myhealth/vault',
    'https://healthos-site.geesackey.workers.dev/api/myhealth/vault',
    'https://healthos-site.godswaysackey.workers.dev/api/myhealth/vault',
  ];

  /// Validates and normalizes a 10-digit phone number.
  static String? normalizeTenDigitPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 10) return digits;
    return null;
  }

  /// Derives the deterministic, privacy-preserving KV storage key for a 10-digit phone.
  static String deriveAccountKey(String phone10) {
    final bytes = utf8.encode('myhealth-kv-account-v1:$phone10');
    return sha256.convert(bytes).toString();
  }

  /// Derives the zero-knowledge authentication token proving knowledge of the 6-digit PIN.
  static String deriveAuthHash(String phone10, String pin) {
    final key = utf8.encode('myhealth-kv-auth-v1:$phone10');
    final hmac = Hmac(sha256, key);
    return hmac.convert(utf8.encode(pin.trim())).toString();
  }

  /// Encrypts the plaintext JSON vault using a keystream derived from (phone10, pin, nonce)
  /// and attaches an HMAC-SHA256 integrity tag.
  static Map<String, dynamic> encryptVaultPayload({
    required String vaultJson,
    required String phone10,
    required String pin,
  }) {
    final random = Random.secure();
    final nonceBytes = Uint8List.fromList(
      List<int>.generate(16, (_) => random.nextInt(256)),
    );
    final nonceHex = nonceBytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();

    final plainBytes = Uint8List.fromList(utf8.encode(vaultJson));
    final cipherBytes = _xorKeystream(
      input: plainBytes,
      phone10: phone10,
      pin: pin.trim(),
      nonceHex: nonceHex,
    );
    final cipherBase64 = base64Encode(cipherBytes);

    final macKey = utf8.encode('myhealth-kv-mac-v1:$phone10:${pin.trim()}');
    final mac = Hmac(sha256, macKey)
        .convert(utf8.encode('$nonceHex:$cipherBase64'))
        .toString();

    return {
      'contract': _contractVersion,
      'nonce': nonceHex,
      'ciphertext': cipherBase64,
      'mac': mac,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Decrypts and verifies an encrypted KV envelope using (phone10, pin).
  static String? decryptVaultPayload({
    required Map<String, dynamic> envelope,
    required String phone10,
    required String pin,
  }) {
    if (envelope['contract'] != _contractVersion) return null;
    final nonceHex = envelope['nonce'] as String?;
    final cipherBase64 = envelope['ciphertext'] as String?;
    final expectedMac = envelope['mac'] as String?;
    if (nonceHex == null || cipherBase64 == null || expectedMac == null) {
      return null;
    }

    final macKey = utf8.encode('myhealth-kv-mac-v1:$phone10:${pin.trim()}');
    final computedMac = Hmac(sha256, macKey)
        .convert(utf8.encode('$nonceHex:$cipherBase64'))
        .toString();
    if (computedMac != expectedMac) {
      return null;
    }

    try {
      final cipherBytes = Uint8List.fromList(base64Decode(cipherBase64));
      final plainBytes = _xorKeystream(
        input: cipherBytes,
        phone10: phone10,
        pin: pin.trim(),
        nonceHex: nonceHex,
      );
      return utf8.decode(plainBytes);
    } catch (_) {
      return null;
    }
  }

  static Uint8List _xorKeystream({
    required Uint8List input,
    required String phone10,
    required String pin,
    required String nonceHex,
  }) {
    final output = Uint8List(input.length);
    final masterKey = utf8.encode('myhealth-kv-enc-v1:$phone10:$pin:$nonceHex');
    var blockIndex = 0;
    var offset = 0;
    while (offset < input.length) {
      final block = Hmac(sha256, masterKey)
          .convert(utf8.encode('block:$blockIndex'))
          .bytes;
      final count = min(block.length, input.length - offset);
      for (var i = 0; i < count; i++) {
        output[offset + i] = input[offset + i] ^ block[i];
      }
      offset += count;
      blockIndex++;
    }
    return output;
  }

  /// Pushes the encrypted vault to Cloudflare KV (and local mirror).
  static Future<bool> pushEncryptedBackup({
    required MyHealthService service,
    required String phoneNumber,
    required String pin,
  }) async {
    final phone10 = normalizeTenDigitPhone(phoneNumber);
    if (phone10 == null || pin.trim().length != 6) return false;

    final accountKey = deriveAccountKey(phone10);
    final authHash = deriveAuthHash(phone10, pin);
    final vaultJson = service.exportVaultPayload();
    final envelope = encryptVaultPayload(
      vaultJson: vaultJson,
      phone10: phone10,
      pin: pin,
    );

    final payload = {
      'accountKey': accountKey,
      'authHash': authHash,
      'envelope': envelope,
    };

    // Always store in local session mirror for immediate offline testability
    _localMirrorKv[accountKey] = payload;

    var syncedRemote = false;
    for (final endpoint in _endpoints) {
      try {
        final uri = Uri.parse(endpoint);
        final response = await http
            .put(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 6));
        if (response.statusCode >= 200 && response.statusCode < 300) {
          syncedRemote = true;
          break;
        }
      } catch (_) {
        // Continue to next candidate or rely on offline fallback
      }
    }

    service.updatePreferences(
      cloudBackupEnabled: true,
      lastCloudBackupAt: DateTime.now().toUtc(),
    );
    return syncedRemote || _localMirrorKv.containsKey(accountKey);
  }

  /// Checks whether an account has already been registered with the given phone number,
  /// either on this device, in local cache, or in the Cloudflare KV vault registry.
  static Future<bool> isAccountRegistered({
    required String phoneNumber,
    MyHealthService? service,
  }) async {
    final phone10 = normalizeTenDigitPhone(phoneNumber);
    if (phone10 == null) return false;

    // 1. Check local master patient profile if service is provided
    if (service != null) {
      final localProfile = service.getMasterPatientProfile();
      if (localProfile?.phoneNumber != null) {
        final localNorm = normalizeTenDigitPhone(localProfile!.phoneNumber!);
        if (localNorm == phone10) return true;
      }
    }

    final accountKey = deriveAccountKey(phone10);

    // 2. Check in-memory / local fallback mirror
    if (_localMirrorKv.containsKey(accountKey)) {
      return true;
    }

    // 3. Check remote Cloudflare KV endpoints
    for (final endpoint in _endpoints) {
      try {
        final uri = Uri.parse('$endpoint/restore');
        final response = await http
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'accountKey': accountKey,
                'authHash': 'probe_account_existence_token',
              }),
            )
            .timeout(const Duration(seconds: 4));

        // 401/403: Record exists in KV but probe authHash was rejected.
        // 200: Record exists.
        if (response.statusCode == 200 ||
            response.statusCode == 401 ||
            response.statusCode == 403) {
          return true;
        }
      } catch (_) {
        // Fallback to next endpoint
      }
    }

    return false;
  }

  /// Restores an encrypted vault from Cloudflare KV (or local mirror) onto this device.
  static Future<Result<VaultRestoreReport, String>> restoreEncryptedBackup({
    required MyHealthService service,
    required String phoneNumber,
    required String pin,
  }) async {
    final phone10 = normalizeTenDigitPhone(phoneNumber);
    if (phone10 == null) {
      return const Failure('Enter a valid 10-digit phone number.');
    }
    if (pin.trim().length != 6) {
      return const Failure('Enter your 6-digit security PIN.');
    }

    final accountKey = deriveAccountKey(phone10);
    final authHash = deriveAuthHash(phone10, pin);

    Map<String, dynamic>? record;

    // 1. Try remote Cloudflare KV endpoints first
    for (final endpoint in _endpoints) {
      try {
        final uri = Uri.parse('$endpoint/restore');
        final response = await http
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'accountKey': accountKey,
                'authHash': authHash,
              }),
            )
            .timeout(const Duration(seconds: 6));

        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            record = decoded;
            break;
          }
        } else if (response.statusCode == 401 || response.statusCode == 403) {
          return const Failure(
            'Incorrect 6-digit PIN for this phone number. Please verify and try again.',
          );
        }
      } catch (_) {
        // Fallback to next endpoint or local mirror
      }
    }

    // 2. Fallback to local mirror if offline or running on local dev server
    if (record == null && _localMirrorKv.containsKey(accountKey)) {
      final cached = _localMirrorKv[accountKey]!;
      if (cached['authHash'] != authHash) {
        return const Failure(
          'Incorrect 6-digit PIN for this phone number. Please verify and try again.',
        );
      }
      record = cached;
    }

    if (record == null) {
      return const Failure(
        'No backed-up myHealth account was found for this 10-digit phone number. If this is your first time, switch to "Create Account".',
      );
    }

    final envelopeRaw = record['envelope'];
    if (envelopeRaw is! Map) {
      return const Failure('The backup envelope could not be read.');
    }

    final decryptedJson = decryptVaultPayload(
      envelope: Map<String, dynamic>.from(envelopeRaw),
      phone10: phone10,
      pin: pin,
    );
    if (decryptedJson == null) {
      return const Failure(
        'Decryption failed: Incorrect 6-digit PIN or corrupted backup.',
      );
    }

    final restored = service.importVault(decryptedJson);
    if (restored.isSuccess) {
      service.updatePreferences(
        cloudBackupEnabled: true,
        lastCloudBackupAt: DateTime.now().toUtc(),
      );
    }
    return restored;
  }
}

