/// Neutral administrative organizational network classifications.
enum HealthNetworkType {
  district('district', 'District'),
  county('county', 'County'),
  municipality('municipality', 'Municipality'),
  province('province', 'Province'),
  region('region', 'Region'),
  healthZone('health_zone', 'Health Zone'),
  faithBasedNetwork('faith_based_network', 'Faith-Based Network'),
  ngoNetwork('ngo_network', 'NGO Network'),
  privateGroup('private_group', 'Private Group'),
  otherAuthorizedNetwork(
    'other_authorized_network',
    'Other Authorized Network',
  );

  final String code;
  final String label;

  const HealthNetworkType(this.code, this.label);

  static HealthNetworkType fromCode(String code) {
    for (final type in HealthNetworkType.values) {
      if (type.code == code) return type;
    }
    throw ArgumentError('Invalid health network type code: $code');
  }

  static HealthNetworkType? tryFromCode(String? code) {
    if (code == null) return null;
    for (final type in HealthNetworkType.values) {
      if (type.code == code) return type;
    }
    return null;
  }
}
