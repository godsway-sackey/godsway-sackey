import 'package:health_centre_app/gs_domain_common.dart';

/// Canonical display and validation helpers for Master Patient Index (MPI)
/// universal person keys.
///
/// The authoritative identifier is always the full universal person key
/// ([EntityId]). A *short code* is a deterministic, human-readable
/// corroboration label (e.g. `UUID-84A-92F-11C`) that lets a patient read an
/// identifier aloud, print it on a card, or confirm it visually with a
/// frontline user without transmitting the whole key.
///
/// Short codes are **not reversible**: they are derived by hashing the key, so
/// a short code can never be used to reconstruct a universal person key.
/// Resolution must always use the full key carried by QR/API payloads.
abstract final class MpiIdentityFormat {
  /// Human-readable prefix for MPI short codes.
  static const String shortCodePrefix = 'UUID';

  /// Placeholder used for masked groups.
  static const String maskToken = '***';

  static const int _groups = 3;
  static const int _groupLength = 3;

  /// Number of characters in the three displayed groups (9 hexadecimal digits).
  static const int shortCodeDigits = _groups * _groupLength;

  /// Offset basis and prime of the 32-bit FNV-1a hash.
  static const int _fnvOffsetBasis = 0x811C9DC5;
  static const int _fnvPrime = 0x01000193;

  /// Derives the display short code for [universalPersonKey].
  static String shortCode(EntityId universalPersonKey) =>
      shortCodeForValue(universalPersonKey.value);

  /// Derives the display short code for a raw universal person key value.
  ///
  /// The derivation is deterministic across native and web targets so the same
  /// person always reads the same code on every device.
  static String shortCodeForValue(String universalPersonKey) {
    final normalised = universalPersonKey.trim();
    if (normalised.isEmpty) {
      throw ArgumentError.value(
        universalPersonKey,
        'universalPersonKey',
        'A universal person key is required to derive a short code.',
      );
    }

    final digits = StringBuffer();
    var hash = _fnv1a32(normalised);
    while (digits.length < shortCodeDigits) {
      // Each pass of the mixer releases four nibbles of the 32-bit hash.
      for (var index = 0; index < 8 && digits.length < shortCodeDigits; index++) {
        final nibble = (hash >> (4 * index)) & 0xF;
        digits.write(nibble.toRadixString(16).toUpperCase());
      }
      hash = _fnv1a32('$normalised#$hash');
    }

    final value = digits.toString();
    final groups = <String>[
      for (var index = 0; index < _groups; index++)
        value.substring(index * _groupLength, (index + 1) * _groupLength),
    ];
    return '$shortCodePrefix-${groups.join('-')}';
  }

  /// Masks a short code for shoulder-surfing safety.
  ///
  /// Only the final group is retained, matching the established myHealth
  /// presentation: `UUID-***-***-11C`.
  static String maskShortCode(String shortCode) {
    final groups = _groupsOf(shortCode);
    if (groups == null) return shortCode;
    final masked = <String>[
      for (var index = 0; index < groups.length; index++)
        index == groups.length - 1 ? groups[index] : maskToken,
    ];
    return '$shortCodePrefix-${masked.join('-')}';
  }

  /// Whether [value] is a well-formed MPI short code.
  static bool isValidShortCode(String value) => _groupsOf(value) != null;

  /// Normalises a user-entered short code (`uuid-84a-92f-11c` → `UUID-84A-92F-11C`).
  ///
  /// Returns null when [value] is not a well-formed short code.
  static String? normaliseShortCode(String value) {
    final groups = _groupsOf(value);
    if (groups == null) return null;
    return '$shortCodePrefix-${groups.join('-')}';
  }

  static List<String>? _groupsOf(String value) {
    final trimmed = value.trim().toUpperCase();
    final parts = trimmed.split('-');
    if (parts.length != _groups + 1) return null;
    if (parts.first != shortCodePrefix.toUpperCase()) return null;

    final groups = parts.sublist(1);
    for (final group in groups) {
      if (group.length != _groupLength) return null;
      if (!RegExp(r'^[0-9A-F]+$').hasMatch(group)) return null;
    }
    return groups;
  }

  /// Exact 32-bit FNV-1a implementation.
  ///
  /// The multiplication is decomposed into 16-bit halves because Dart web
  /// targets evaluate bitwise operations with 32-bit semantics; a naive 32-bit
  /// multiply would silently lose precision there and produce different codes
  /// on web and native.
  static int _fnv1a32(String input) {
    var hash = _fnvOffsetBasis;
    for (final unit in input.codeUnits) {
      hash = (hash ^ (unit & 0xFF)) & 0xFFFFFFFF;
      hash = _multiply32(hash, _fnvPrime);
    }
    return hash;
  }

  static int _multiply32(int a, int b) {
    final aLow = a & 0xFFFF;
    final aHigh = (a >> 16) & 0xFFFF;
    final bLow = b & 0xFFFF;
    final bHigh = (b >> 16) & 0xFFFF;

    final low = aLow * bLow;
    final mid = (aLow * bHigh + aHigh * bLow) & 0xFFFF;
    return (low + (mid << 16)) & 0xFFFFFFFF;
  }
}
