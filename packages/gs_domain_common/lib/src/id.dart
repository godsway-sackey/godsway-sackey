import 'dart:math';

/// A strongly typed identifier for domain entities.
class EntityId {
  final String value;

  const EntityId(this.value);

  /// Generates a random RFC 4122 v4 UUID, optionally prefixed.
  factory EntityId.generate([String? prefix]) {
    final uuid = _generateUuidV4();
    return EntityId(prefix != null ? '$prefix-$uuid' : uuid);
  }

  static String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant RFC 4122

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EntityId &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
