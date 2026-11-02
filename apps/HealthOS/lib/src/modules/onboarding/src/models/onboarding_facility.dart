import 'package:health_centre_app/gs_healthos_core.dart';

class OnboardingFacility {
  final String id;
  final String name;
  final String identifier;
  final FacilityTier tier;
  final String ownership;
  final String region;
  final String district;
  final String subdistrict;
  final String communityOrTown;
  final String contactPhone;
  final String contactEmail;
  final int catchmentPopulation;
  final List<String> catchmentCommunities;
  final String? logoUrl;
  final bool isOnboarded;
  final String? facilityCode;
  final bool isCloudRegistered;
  final String? cloudUrl;
  final String? hubAddress;

  const OnboardingFacility({
    required this.id,
    required this.name,
    required this.identifier,
    required this.tier,
    this.ownership = 'Government',
    required this.region,
    required this.district,
    required this.subdistrict,
    required this.communityOrTown,
    required this.contactPhone,
    required this.contactEmail,
    this.catchmentPopulation = 0,
    this.catchmentCommunities = const [],
    this.logoUrl,
    this.isOnboarded = false,
    this.facilityCode,
    this.isCloudRegistered = false,
    this.cloudUrl,
    this.hubAddress,
  });

  String get displayFacilityCode {
    if (facilityCode != null && facilityCode!.trim().isNotEmpty) {
      return facilityCode!.trim().toUpperCase();
    }
    final prefix = tier.usesChpsWorkspace ? 'CHPS' : 'HC';
    final raw = (identifier.isNotEmpty ? identifier : id)
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toUpperCase();
    final part1 = raw.length >= 4 ? raw.substring(0, 4) : raw.padRight(4, 'X');
    final part2 = raw.length >= 6
        ? raw.substring(4, 6)
        : (raw.length > 4 ? raw.substring(4) : 'M7');
    return '$prefix-$part1-$part2';
  }

  String get displayShareUrl {
    if (cloudUrl != null && cloudUrl!.trim().isNotEmpty) {
      return cloudUrl!.trim();
    }
    return 'https://healthos-api.geesackey.workers.dev/f/$id';
  }

  String get displayHubAddress {
    if (hubAddress != null && hubAddress!.trim().isNotEmpty) {
      return hubAddress!.trim();
    }
    return 'http://192.168.1.10:8443';
  }

  String get displayPairingCode {
    var hash = 0;
    for (final unit in id.codeUnits) {
      hash = ((hash * 31) + unit) & 0x7fffffff;
    }
    final six = (hash % 900000) + 100000;
    final s = six.toString();
    return '${s.substring(0, 3)}-${s.substring(3, 6)}';
  }

  OnboardingFacility copyWith({
    String? id,
    String? name,
    String? identifier,
    FacilityTier? tier,
    String? ownership,
    String? region,
    String? district,
    String? subdistrict,
    String? communityOrTown,
    String? contactPhone,
    String? contactEmail,
    int? catchmentPopulation,
    List<String>? catchmentCommunities,
    String? logoUrl,
    bool? isOnboarded,
    String? facilityCode,
    bool? isCloudRegistered,
    String? cloudUrl,
    String? hubAddress,
  }) {
    return OnboardingFacility(
      id: id ?? this.id,
      name: name ?? this.name,
      identifier: identifier ?? this.identifier,
      tier: tier ?? this.tier,
      ownership: ownership ?? this.ownership,
      region: region ?? this.region,
      district: district ?? this.district,
      subdistrict: subdistrict ?? this.subdistrict,
      communityOrTown: communityOrTown ?? this.communityOrTown,
      contactPhone: contactPhone ?? this.contactPhone,
      contactEmail: contactEmail ?? this.contactEmail,
      catchmentPopulation: catchmentPopulation ?? this.catchmentPopulation,
      catchmentCommunities: catchmentCommunities ?? this.catchmentCommunities,
      logoUrl: logoUrl ?? this.logoUrl,
      isOnboarded: isOnboarded ?? this.isOnboarded,
      facilityCode: facilityCode ?? this.facilityCode,
      isCloudRegistered: isCloudRegistered ?? this.isCloudRegistered,
      cloudUrl: cloudUrl ?? this.cloudUrl,
      hubAddress: hubAddress ?? this.hubAddress,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'identifier': identifier,
        'tier': tier.code,
        'ownership': ownership,
        'region': region,
        'district': district,
        'subdistrict': subdistrict,
        'communityOrTown': communityOrTown,
        'contactPhone': contactPhone,
        'contactEmail': contactEmail,
        'catchmentPopulation': catchmentPopulation,
        'catchmentCommunities': catchmentCommunities,
        'logoUrl': logoUrl,
        'isOnboarded': isOnboarded,
        'facilityCode': facilityCode,
        'isCloudRegistered': isCloudRegistered,
        'cloudUrl': cloudUrl,
        'hubAddress': hubAddress,
      };

  factory OnboardingFacility.fromJson(Map<String, dynamic> json) =>
      OnboardingFacility(
        id: json['id'] as String? ?? 'fac-default',
        name: json['name'] as String? ?? '',
        identifier: json['identifier'] as String? ?? '',
        tier: FacilityTierDetails.fromCode(json['tier'] as String?),
        ownership: json['ownership'] as String? ?? 'Government',
        region: json['region'] as String? ?? '',
        district: json['district'] as String? ?? '',
        subdistrict: json['subdistrict'] as String? ?? '',
        communityOrTown: json['communityOrTown'] as String? ?? '',
        contactPhone: json['contactPhone'] as String? ?? '',
        contactEmail: json['contactEmail'] as String? ?? '',
        catchmentPopulation: json['catchmentPopulation'] as int? ?? 0,
        catchmentCommunities: (json['catchmentCommunities'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        logoUrl: json['logoUrl'] as String?,
        isOnboarded: json['isOnboarded'] as bool? ?? false,
        facilityCode: json['facilityCode'] as String?,
        isCloudRegistered: json['isCloudRegistered'] as bool? ?? false,
        cloudUrl: json['cloudUrl'] as String?,
        hubAddress: json['hubAddress'] as String?,
      );
}
