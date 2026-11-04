import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart';

import '../data/health_centre_local_store.dart';
import '../data/local_storage_adapter.dart';
import '../domain/facility.dart';
import '../domain/worker.dart';

/// A *staff-only* invitation. Never a shared clinical database, facility
/// encryption key, administrator entitlement, or online account credential.
class IssuedOfflineStaffAccess {
  const IssuedOfflineStaffAccess({
    required this.fileContent,
    required this.filename,
    required this.verificationCode,
  });

  final String fileContent;
  final String filename;

  /// Compare out of band with the administrator, NEVER with the access file.
  final String verificationCode;
}

class VerifiedOfflineStaffAccess {
  const VerifiedOfflineStaffAccess({
    required this.facility,
    required this.staff,
    required this.issuerPublicKey,
    required this.verificationCode,
  });

  final Facility facility;
  final Worker staff;
  final String issuerPublicKey;
  final String verificationCode;
}

/// Offline-issued Ed25519 identity + AES-256-GCM file envelope. The trust root
/// is the issuer key fingerprint independently communicated by the admin.
/// The signing passphrase NEVER leaves the admin device, and is NOT stored.
abstract final class OfflineStaffAccessService {
  static const contract = 'healthos-signed-staff-access-v3';
  static const _issuerDomain = 'healthos-staff-issuer-v3:';
  static const _trustedPrefix = 'healthos_trusted_staff_issuer_v3:';
  static const _adminPrefix = 'healthos_admin_staff_issuer_v3:';
  static const _maxFileBytes = 256000;
  static const _iterations = 210000;

  static final _ed25519 = Ed25519();
  static final _aes = AesGcm.with256bits();
  static final _pbkdf2 = Pbkdf2.hmacSha256(
    iterations: _iterations,
    bits: 256,
  );

  static List<int> _randomBytes(int n) {
    final random = Random.secure();
    return List<int>.generate(n, (_) => random.nextInt(256));
  }

  static String _hex(List<int> bytes) =>
      bytes.map((e) => e.toRadixString(16).padLeft(2, '0')).join();

  static String fingerprint(List<int> publicKey) {
    final digest = sha256.convert([
      ...utf8.encode('HealthOS offline staff issuer v3:'),
      ...publicKey,
    ]).bytes;
    final code = _hex(digest).substring(0, 20).toUpperCase();
    return '${code.substring(0, 5)}-${code.substring(5, 10)}-'
        '${code.substring(10, 15)}-${code.substring(15, 20)}';
  }

  static String _normalizeCode(String value) =>
      value.toUpperCase().replaceAll(RegExp(r'[^0-9A-F]'), '');

  static Future<SimpleKeyPair> _issuerKey({
    required String facilityId,
    required String signingPassphrase,
  }) async {
    if (signingPassphrase.trim().length < 20) {
      throw StateError(
        'Use a private administrator signing passphrase of at least 20 characters.',
      );
    }
    // Domain-separated, facility-bound key. An admin must keep a high-entropy
    // signing phrase offline; the private key is never exported or persisted.
    final derived = await _pbkdf2.deriveKeyFromPassword(
      password: signingPassphrase,
      nonce: utf8.encode('$_issuerDomain$facilityId'),
    );
    final bytes = await derived.extractBytes();
    return _ed25519.newKeyPairFromSeed(bytes);
  }

  static bool _isStaffOnly(Worker worker) {
    if (!worker.active || worker.id.isEmpty || worker.username.isEmpty ||
        worker.username.trim().toLowerCase() == 'admin' ||
        worker.role.toLowerCase().contains('admin') ||
        worker.role.toLowerCase().contains('in-charge') ||
        worker.permissions.contains(WorkerPermission.facilityManage)) {
      return false;
    }
    return true;
  }

  static Future<IssuedOfflineStaffAccess> issue({
    required Worker administrator,
    required Facility facility,
    required Worker staff,
    required String signingPassphrase,
    required String filePassword,
  }) async {
    if (!administrator.isAdmin || !administrator.active) {
      throw StateError('Only a signed-in administrator can issue staff access.');
    }
    final store = HealthCentreLocalStore.instance;
    final active = await store.workers.getActiveWorker();
    final storedFacility = await store.facility.getFacility();
    final workers = await store.workers.getWorkers();
    if (active == null || active.id != administrator.id ||
        storedFacility == null || storedFacility.id != facility.id ||
        !workers.any((w) => w.id == staff.id &&
            w.username == staff.username)) {
      throw StateError('Verified administrator and local facility are required.');
    }
    if (!_isStaffOnly(staff)) {
      throw StateError('Only active, non-admin staff access may be exported.');
    }
    if (filePassword.trim().length < 20 ||
        filePassword == signingPassphrase) {
      throw StateError(
        'Choose a different, strong file unlock password (20+ characters).',
      );
    }
    final keyPair = await _issuerKey(
      facilityId: facility.id,
      signingPassphrase: signingPassphrase,
    );
    try {
      final publicKey = await keyPair.extractPublicKey();
      final publicBase64 = base64Encode(publicKey.bytes);
      final saved = await LocalStorageAdapter.getString(
        '$_adminPrefix${facility.id}',
      );
      if (saved != null && saved != publicBase64) {
        throw StateError('The signing key differs from this facility\'s '
            'original administrator key. Use the original signing passphrase.');
      }
      final issued = DateTime.now().toUtc();
      final payload = <String, dynamic>{
        'contract': contract,
        'facility': facility.toJson(),
        'worker': <String, dynamic>{
          'id': staff.id,
          'displayName': staff.displayName,
          'username': staff.username,
          'role': staff.role,
          'permissions': staff.permissions.map((p) => p.value).toList(),
        },
        'issuedBy': administrator.id,
        'issuedAt': issued.toIso8601String(),
        'expiresAt': issued.add(const Duration(days: 30)).toIso8601String(),
      };
      final signature = await _ed25519.sign(
        utf8.encode(jsonEncode(payload)), keyPair: keyPair,
      );
      final signed = jsonEncode({
        'payload': payload,
        'issuerPublicKey': publicBase64,
        'signature': base64Encode(signature.bytes),
      });
      final salt = _randomBytes(16);
      final key = await _pbkdf2.deriveKeyFromPassword(
        password: filePassword, nonce: salt,
      );
      final encrypted = await _aes.encrypt(
        utf8.encode(signed),
        secretKey: key,
        aad: utf8.encode(contract),
      );
      final encoded = jsonEncode({
        'contract': contract,
        'kdf': 'pbkdf2-hmac-sha256',
        'iterations': _iterations,
        'salt': base64Encode(salt),
        'nonce': base64Encode(encrypted.nonce),
        'ciphertext': base64Encode(encrypted.cipherText),
        'mac': base64Encode(encrypted.mac.bytes),
      });
      if (encoded.length > _maxFileBytes) {
        throw StateError('Access file exceeds the maximum supported size.');
      }
      await LocalStorageAdapter.setString(
        '$_adminPrefix${facility.id}', publicBase64,
      );
      final safeUser = staff.username.toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9_-]'), '-');
      return IssuedOfflineStaffAccess(
        fileContent: encoded,
        filename: 'healthos-staff-$safeUser.healthos',
        verificationCode: fingerprint(publicKey.bytes),
      );
    } finally {
      keyPair.destroy();
    }
  }

  static Future<VerifiedOfflineStaffAccess> verify({
    required String fileContent,
    required String filePassword,
    required String administratorVerificationCode,
  }) async {
    if (fileContent.length > _maxFileBytes) {
      throw const FormatException('The staff access file is too large.');
    }
    if (filePassword.isEmpty ||
        _normalizeCode(administratorVerificationCode).length != 20) {
      throw StateError('Enter the file password and the independent '
          'administrator verification code.');
    }
    Map<String, dynamic> outer;
    try {
      outer = Map<String, dynamic>.from(jsonDecode(fileContent) as Map);
    } catch (_) {
      throw const FormatException('Invalid HealthOS staff access file.');
    }
    if (outer['contract'] != contract ||
        outer['kdf'] != 'pbkdf2-hmac-sha256' ||
        outer['iterations'] != _iterations) {
      throw const FormatException('Unsupported staff access file version.');
    }
    Map<String, dynamic> signed;
    try {
      final salt = base64Decode(outer['salt'] as String);
      final nonce = base64Decode(outer['nonce'] as String);
      final mac = base64Decode(outer['mac'] as String);
      final ciphertext = base64Decode(outer['ciphertext'] as String);
      if (salt.length != 16 || nonce.length != 12 || mac.length != 16) {
        throw const FormatException('Invalid encryption parameters.');
      }
      final key = await _pbkdf2.deriveKeyFromPassword(
        password: filePassword, nonce: salt,
      );
      final raw = await _aes.decrypt(
        SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
        secretKey: key,
        aad: utf8.encode(contract),
      );
      signed = Map<String, dynamic>.from(jsonDecode(utf8.decode(raw)) as Map);
    } catch (_) {
      throw StateError('The file password is wrong or the encrypted '
          'access file has been altered.');
    }
    Map<String, dynamic> payload;
    List<int> publicKeyBytes;
    List<int> signatureBytes;
    try {
      payload = Map<String, dynamic>.from(signed['payload'] as Map);
      publicKeyBytes = base64Decode(signed['issuerPublicKey'] as String);
      signatureBytes = base64Decode(signed['signature'] as String);
      if (publicKeyBytes.length != 32 || signatureBytes.length != 64) {
        throw const FormatException('Invalid signature size.');
      }
    } catch (_) {
      throw const FormatException('Malformed issuer signature.');
    }
    if (payload['contract'] != contract) {
      throw const FormatException('Wrong invitation contract.');
    }
    final code = fingerprint(publicKeyBytes);
    if (_normalizeCode(administratorVerificationCode) !=
        _normalizeCode(code)) {
      throw StateError('The administrator verification code does not match '
          'the file issuer. Confirm it directly with your administrator.');
    }
    final isAuthentic = await _ed25519.verify(
      utf8.encode(jsonEncode(payload)),
      signature: Signature(
        signatureBytes,
        publicKey: SimplePublicKey(
          publicKeyBytes, type: KeyPairType.ed25519),
      ),
    );
    if (!isAuthentic) {
      throw StateError('The administrator signature is invalid.');
    }
    final issuedAt = DateTime.tryParse(payload['issuedAt'] as String? ?? '');
    final expiresAt = DateTime.tryParse(payload['expiresAt'] as String? ?? '');
    final now = DateTime.now().toUtc();
    if (issuedAt == null || expiresAt == null ||
        issuedAt.isAfter(now.add(const Duration(minutes: 5))) ||
        !expiresAt.isAfter(now) ||
        expiresAt.difference(issuedAt) > const Duration(days: 30)) {
      throw StateError('Staff access file expired or has invalid dates. '
          'Request a new file from the administrator.');
    }
    final facility = Facility.fromJson(
      Map<String, dynamic>.from(payload['facility'] as Map),
    );
    final rawWorker = Map<String, dynamic>.from(payload['worker'] as Map);
    final workerId = rawWorker['id'] as String? ?? '';
    final username = rawWorker['username'] as String? ?? '';
    final role = rawWorker['role'] as String? ?? '';
    final name = rawWorker['displayName'] as String? ?? '';
    final rawPermissions = (rawWorker['permissions'] as List?)
        ?.map((v) => v.toString()).toList() ?? <String>[];
    final validPermissions =
        WorkerPermission.values.map((p) => p.value).toSet();
    if (workerId.trim().isEmpty || username.trim().isEmpty ||
        name.trim().isEmpty || role.trim().isEmpty ||
        rawPermissions.isEmpty ||
        rawPermissions.toSet().length != rawPermissions.length ||
        rawPermissions.any((p) => !validPermissions.contains(p))) {
      throw const FormatException('The signed worker profile is invalid.');
    }
    final permissions = WorkerPermission.values
        .where((p) => rawPermissions.contains(p.value)).toList();
    final worker = Worker(
      id: workerId,
      displayName: name,
      username: username,
      pinHash: '', // Local PIN is chosen on the receiving device, never issued.
      role: role,
      permissions: permissions,
    );
    if (!_isStaffOnly(worker)) {
      throw StateError('Administrator privileges cannot be imported '
          'through a staff access file.');
    }
    final existingIssuer = await LocalStorageAdapter.getString(
      '$_trustedPrefix${facility.id}',
    );
    final encodedPublicKey = base64Encode(publicKeyBytes);
    if (existingIssuer != null && existingIssuer != encodedPublicKey) {
      throw StateError('This device already trusts a different '
          'issuer for this facility.');
    }
    return VerifiedOfflineStaffAccess(
      facility: facility,
      staff: worker,
      issuerPublicKey: encodedPublicKey,
      verificationCode: code,
    );
  }

  static Future<void> install({
    required VerifiedOfflineStaffAccess verified,
    required String localPin,
  }) async {
    if (!RegExp(r'^\d{6,}$').hasMatch(localPin)) {
      throw StateError('Choose a local PIN containing at least 6 digits.');
    }
    final store = HealthCentreLocalStore.instance;
    final savedFacility = await store.facility.getFacility();
    final existingWorkers = await store.workers.getWorkers();
    if (savedFacility != null &&
        savedFacility.id != verified.facility.id) {
      throw StateError('This device belongs to another facility. '
          'No records were replaced.');
    }
    if (existingWorkers.any((w) =>
        w.id == verified.staff.id ||
        w.username.toLowerCase() ==
            verified.staff.username.toLowerCase())) {
      throw StateError('This staff account is already registered here.');
    }
    final trusted = await LocalStorageAdapter.getString(
      '$_trustedPrefix${verified.facility.id}',
    );
    if (trusted != null && trusted != verified.issuerPublicKey) {
      throw StateError('The signed facility issuer does not match this device.');
    }
    final worker = Worker(
      id: verified.staff.id,
      displayName: verified.staff.displayName,
      username: verified.staff.username,
      pinHash: Worker.hashPin(localPin),
      role: verified.staff.role,
      permissions: verified.staff.permissions,
    );
    await store.installOfflineStaffEnrollment(
      facility: verified.facility,
      worker: worker,
    );
    await LocalStorageAdapter.setString(
      '$_trustedPrefix${verified.facility.id}',
      verified.issuerPublicKey,
    );
  }
}
