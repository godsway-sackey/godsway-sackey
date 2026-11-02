import 'package:health_centre_app/gs_domain_common.dart';
import 'network_type.dart';

/// Authorized administrative or operational grouping of facilities
/// (e.g. Ghana district health administration, NGO programme network, faith-based group).
class HealthNetwork {
  final EntityId id;
  final EntityId organisationId;

  /// Optional parent network, allowing an organisation → network → child
  /// network → facility hierarchy without introducing a country-specific fork.
  final EntityId? parentNetworkId;
  final String name;
  final HealthNetworkType type;
  final String countryCode;

  const HealthNetwork({
    required this.id,
    required this.organisationId,
    this.parentNetworkId,
    required this.name,
    required this.type,
    required this.countryCode,
  });

  Map<String, dynamic> toJson() => {
    'id': id.value,
    'organisationId': organisationId.value,
    if (parentNetworkId != null) 'parentNetworkId': parentNetworkId!.value,
    'name': name,
    'type': type.code,
    'countryCode': countryCode,
  };

  factory HealthNetwork.fromJson(Map<String, dynamic> json) {
    return HealthNetwork(
      id: EntityId(json['id'] as String),
      organisationId: EntityId(json['organisationId'] as String),
      parentNetworkId: json['parentNetworkId'] == null
          ? null
          : EntityId(json['parentNetworkId'] as String),
      name: json['name'] as String,
      type: HealthNetworkType.fromCode(json['type'] as String),
      countryCode: json['countryCode'] as String,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthNetwork &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organisationId == other.organisationId &&
          parentNetworkId == other.parentNetworkId &&
          name == other.name &&
          type == other.type &&
          countryCode == other.countryCode;

  @override
  int get hashCode =>
      Object.hash(id, organisationId, parentNetworkId, name, type, countryCode);
}
