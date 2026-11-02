import 'package:health_centre_app/gs_domain_common.dart';

/// Commercial or administrative legal entity owning or overseeing facilities.
class Organisation {
  final EntityId id;
  final String name;
  final String countryCode;
  final String? licenseIdentifier;

  const Organisation({
    required this.id,
    required this.name,
    required this.countryCode,
    this.licenseIdentifier,
  });

  Map<String, dynamic> toJson() => {
    'id': id.value,
    'name': name,
    'countryCode': countryCode,
    if (licenseIdentifier != null) 'licenseIdentifier': licenseIdentifier,
  };

  factory Organisation.fromJson(Map<String, dynamic> json) {
    return Organisation(
      id: EntityId(json['id'] as String),
      name: json['name'] as String,
      countryCode: json['countryCode'] as String,
      licenseIdentifier: json['licenseIdentifier'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Organisation &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          countryCode == other.countryCode &&
          licenseIdentifier == other.licenseIdentifier;

  @override
  int get hashCode => Object.hash(id, name, countryCode, licenseIdentifier);
}
