import 'package:gs_mpi/gs_mpi.dart';

import '../models/myhealth_backup.dart';
import '../models/myhealth_qr.dart';
import '../models/myhealth_share.dart';

/// Which ecosystem contract a scanned document belongs to.
enum ScannedDocumentKind {
  pairing,
  identity,
  shareToken,
  vaultBackup,
  plainText,
}

/// A decoded scanned document, together with the raw text that produced it.
///
/// The raw text is always retained so the caller can audit what was scanned,
/// even when nothing recognised it.
class ScannedDocument {
  final ScannedDocumentKind kind;
  final String raw;
  final PairingQrPayload? pairing;
  final MpiIdentityQrPayload? identity;
  final OfflineShareToken? shareToken;
  final MyHealthVaultBackup? backup;
  final String? error;

  const ScannedDocument({
    required this.kind,
    required this.raw,
    this.pairing,
    this.identity,
    this.shareToken,
    this.backup,
    this.error,
  });

  const ScannedDocument.error(String message, {required this.raw})
      : kind = ScannedDocumentKind.plainText,
        pairing = null,
        identity = null,
        shareToken = null,
        backup = null,
        error = message;

  bool get hasError => error != null;

  /// Short label describing what was recognised.
  String get kindLabel => switch (kind) {
        ScannedDocumentKind.pairing => 'Facility pairing pass',
        ScannedDocumentKind.identity => 'MPI patient identity',
        ScannedDocumentKind.shareToken => 'Offline share token',
        ScannedDocumentKind.vaultBackup => 'myHealth vault backup',
        ScannedDocumentKind.plainText => 'Unrecognised code',
      };
}

/// Builds and interprets every QR contract myHealth produces or consumes.
///
/// Decoding is contract-first: the document name is checked before any payload
/// field is trusted, and an unrecognised code is reported rather than guessed
/// at.
class MyHealthQrService {
  const MyHealthQrService();

  /// Decodes [raw] into whichever known contract it matches.
  static ScannedDocument decode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const ScannedDocument.error(
        'Nothing was scanned. Point the camera at a facility or patient code.',
        raw: '',
      );
    }

    final pairing = PairingQrPayload.tryDecode(trimmed);
    if (pairing != null) {
      return ScannedDocument(
        kind: ScannedDocumentKind.pairing,
        raw: trimmed,
        pairing: pairing,
      );
    }

    final identity = MpiIdentityQrPayload.tryDecode(trimmed);
    if (identity != null) {
      return ScannedDocument(
        kind: ScannedDocumentKind.identity,
        raw: trimmed,
        identity: identity,
      );
    }

    final token = OfflineShareToken.tryDecode(trimmed);
    if (token != null) {
      return ScannedDocument(
        kind: ScannedDocumentKind.shareToken,
        raw: trimmed,
        shareToken: token,
      );
    }

    final backup = MyHealthVaultBackup.tryDecode(trimmed);
    if (backup != null) {
      return ScannedDocument(
        kind: ScannedDocumentKind.vaultBackup,
        raw: trimmed,
        backup: backup,
      );
    }

    if (OfflineShareToken.looksLike(trimmed)) {
      return ScannedDocument.error(
        'That share token failed its integrity check and was rejected.',
        raw: trimmed,
      );
    }

    return ScannedDocument(
      kind: ScannedDocumentKind.plainText,
      raw: trimmed,
      error: 'This code is not in a contract myHealth recognises.',
    );
  }

  /// Creates a time-locked token for [bundle].
  OfflineShareToken createShareToken({
    required MyHealthShareBundle bundle,
    Duration ttl = OfflineShareToken.defaultTtl,
    DateTime? issuedAt,
  }) =>
      OfflineShareToken.create(bundle: bundle, ttl: ttl, issuedAt: issuedAt);

  /// Measures a prospective QR payload against camera-friendly limits.
  QrFit evaluate(String payload) => QrCapacity.evaluate(payload);
}
