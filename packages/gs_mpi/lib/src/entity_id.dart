import 'package:uuid/uuid.dart';

/// Immutable RFC 4122 v4 UUID Entity Identifier.
class EntityId {
  final String value;

  const EntityId(this.value);

  static EntityId generate([String? prefix]) {
    final raw = const Uuid().v4();
    return EntityId(prefix != null && prefix.isNotEmpty ? '${prefix}_$raw' : raw);
  }

  static EntityId fromString(String val) => EntityId(val);

  @override
  String toString() => value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EntityId &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}
