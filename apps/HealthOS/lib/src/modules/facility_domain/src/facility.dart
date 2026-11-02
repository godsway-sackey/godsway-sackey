import 'package:health_centre_app/gs_domain_common.dart';
import 'facility_type.dart';

enum FacilityStatus { active, suspended, retired }

/// Operational care delivery facility.
class Facility {
  final EntityId id;
  final EntityId organisationId;
  final EntityId? networkId;
  final String name;
  final FacilityType type;
  final String countryCode;
  final FacilityStatus status;
  final String operationalTier;
  final Map<String, dynamic> metadata;

  const Facility({
    required this.id,
    required this.organisationId,
    this.networkId,
    required this.name,
    required this.type,
    required this.countryCode,
    this.status = FacilityStatus.active,
    this.operationalTier = 'standard',
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() => {
    'id': id.value,
    'organisationId': organisationId.value,
    if (networkId != null) 'networkId': networkId!.value,
    'name': name,
    'type': type.code,
    'countryCode': countryCode,
    'status': status.name,
    'operationalTier': operationalTier,
    'metadata': metadata,
  };

  factory Facility.fromJson(Map<String, dynamic> json) {
    return Facility(
      id: EntityId(json['id'] as String),
      organisationId: EntityId(json['organisationId'] as String),
      networkId: json['networkId'] != null
          ? EntityId(json['networkId'] as String)
          : null,
      name: json['name'] as String,
      type: FacilityType.fromCode(json['type'] as String),
      countryCode: json['countryCode'] as String,
      status: FacilityStatus.values.byName(
        json['status'] as String? ?? 'active',
      ),
      operationalTier: json['operationalTier'] as String? ?? 'standard',
      metadata: Map<String, dynamic>.from(json['metadata'] as Map? ?? {}),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Facility &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organisationId == other.organisationId &&
          networkId == other.networkId &&
          name == other.name &&
          type == other.type &&
          countryCode == other.countryCode &&
          status == other.status &&
          operationalTier == other.operationalTier;

  @override
  int get hashCode => Object.hash(
    id,
    organisationId,
    networkId,
    name,
    type,
    countryCode,
    status,
    operationalTier,
  );
}
