import 'package:health_centre_app/gs_country_profiles.dart';
import 'package:meta/meta.dart';

@immutable
class FacilityCapabilities {
  final bool opd;
  final bool diagnostics;
  final bool anc;
  final bool pnc;
  final bool cwc;
  final bool immunisation;
  final bool familyPlanning;
  final bool authorisedDelivery;
  final bool observationBeds;
  final bool nhisClaims;

  const FacilityCapabilities({
    this.opd = true,
    this.diagnostics = true,
    this.anc = true,
    this.pnc = true,
    this.cwc = true,
    this.immunisation = true,
    this.familyPlanning = true,
    this.authorisedDelivery = true,
    this.observationBeds = true,
    this.nhisClaims = true,
  });

  FacilityCapabilities copyWith({
    bool? opd,
    bool? diagnostics,
    bool? anc,
    bool? pnc,
    bool? cwc,
    bool? immunisation,
    bool? familyPlanning,
    bool? authorisedDelivery,
    bool? observationBeds,
    bool? nhisClaims,
  }) {
    return FacilityCapabilities(
      opd: opd ?? this.opd,
      diagnostics: diagnostics ?? this.diagnostics,
      anc: anc ?? this.anc,
      pnc: pnc ?? this.pnc,
      cwc: cwc ?? this.cwc,
      immunisation: immunisation ?? this.immunisation,
      familyPlanning: familyPlanning ?? this.familyPlanning,
      authorisedDelivery: authorisedDelivery ?? this.authorisedDelivery,
      observationBeds: observationBeds ?? this.observationBeds,
      nhisClaims: nhisClaims ?? this.nhisClaims,
    );
  }

  Map<String, dynamic> toJson() => {
        'opd': opd,
        'diagnostics': diagnostics,
        'anc': anc,
        'pnc': pnc,
        'cwc': cwc,
        'immunisation': immunisation,
        'familyPlanning': familyPlanning,
        'authorisedDelivery': authorisedDelivery,
        'observationBeds': observationBeds,
        'nhisClaims': nhisClaims,
      };

  factory FacilityCapabilities.fromJson(Map<String, dynamic> json) =>
      FacilityCapabilities(
        opd: json['opd'] as bool? ?? true,
        diagnostics: json['diagnostics'] as bool? ?? true,
        anc: json['anc'] as bool? ?? true,
        pnc: json['pnc'] as bool? ?? true,
        cwc: json['cwc'] as bool? ?? true,
        immunisation: json['immunisation'] as bool? ?? true,
        familyPlanning: json['familyPlanning'] as bool? ?? true,
        authorisedDelivery: json['authorisedDelivery'] as bool? ?? true,
        observationBeds: json['observationBeds'] as bool? ?? true,
        nhisClaims: json['nhisClaims'] as bool? ?? true,
      );
}

@immutable
class Facility {
  final String id;
  final String name;
  final String region;
  final String district;
  final String subdistrict;
  final String community;
  /// Human-readable address or landmark; blank for legacy records.
  final String locationDescription;
  final String country;
  final String ownership;
  final String facilityType;
  final String hefraLicenceNumber;
  final String nhiaProviderCode;
  final bool evaluationMode;
  final String licenceEvidence;
  final int stationCount;
  final int observationBedCount;
  final FacilityCapabilities capabilities;
  final DateTime createdAt;

  const Facility({
    required this.id,
    required this.name,
    this.region = '',
    required this.district,
    this.subdistrict = '',
    required this.community,
    this.locationDescription = '',
    this.country = 'Ghana',
    this.ownership = 'Government',
    this.facilityType = 'HEALTH_CENTRE',
    this.hefraLicenceNumber = 'HeFRA/HC/VR/019',
    this.nhiaProviderCode = 'NHIS-B1-77402',
    this.evaluationMode = true,
    this.licenceEvidence =
        'HeFRA Primary Health Centre / Clinic Level B1 Licensed',
    this.stationCount = 3,
    this.observationBedCount = 6,
    this.capabilities = const FacilityCapabilities(),
    required this.createdAt,
  });

  Facility copyWith({
    String? id,
    String? name,
    String? region,
    String? district,
    String? subdistrict,
    String? community,
    String? locationDescription,
    String? country,
    String? ownership,
    String? facilityType,
    String? hefraLicenceNumber,
    String? nhiaProviderCode,
    bool? evaluationMode,
    String? licenceEvidence,
    int? stationCount,
    int? observationBedCount,
    FacilityCapabilities? capabilities,
    DateTime? createdAt,
  }) {
    return Facility(
      id: id ?? this.id,
      name: name ?? this.name,
      region: region ?? this.region,
      district: district ?? this.district,
      subdistrict: subdistrict ?? this.subdistrict,
      community: community ?? this.community,
      locationDescription: locationDescription ?? this.locationDescription,
      country: country ?? this.country,
      ownership: ownership ?? this.ownership,
      facilityType: facilityType ?? this.facilityType,
      hefraLicenceNumber: hefraLicenceNumber ?? this.hefraLicenceNumber,
      nhiaProviderCode: nhiaProviderCode ?? this.nhiaProviderCode,
      evaluationMode: evaluationMode ?? this.evaluationMode,
      licenceEvidence: licenceEvidence ?? this.licenceEvidence,
      stationCount: stationCount ?? this.stationCount,
      observationBedCount: observationBedCount ?? this.observationBedCount,
      capabilities: capabilities ?? this.capabilities,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'region': region,
        'district': district,
        'subdistrict': subdistrict,
        'community': community,
        'locationDescription': locationDescription,
        'country': country,
        'ownership': ownership,
        'facilityType': facilityType,
        'hefraLicenceNumber': hefraLicenceNumber,
        'nhiaProviderCode': nhiaProviderCode,
        'evaluationMode': evaluationMode,
        'licenceEvidence': licenceEvidence,
        'stationCount': stationCount,
        'observationBedCount': observationBedCount,
        'capabilities': capabilities.toJson(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Facility.fromJson(Map<String, dynamic> json) => Facility(
        id: json['id'] as String,
        name: json['name'] as String,
        region: json['region'] as String? ?? '',
        district: json['district'] as String,
        subdistrict: json['subdistrict'] as String? ?? '',
        community: json['community'] as String? ?? '',
        locationDescription: json['locationDescription'] as String? ?? '',
        country: json['country'] as String? ?? 'Ghana',
        ownership: json['ownership'] as String? ?? 'Government',
        facilityType: json['facilityType'] as String? ?? 'HEALTH_CENTRE',
        hefraLicenceNumber:
            json['hefraLicenceNumber'] as String? ?? 'HeFRA/HC/VR/019',
        nhiaProviderCode:
            json['nhiaProviderCode'] as String? ?? 'NHIS-B1-77402',
        evaluationMode: json['evaluationMode'] as bool? ?? true,
        licenceEvidence: json['licenceEvidence'] as String? ??
            'HeFRA Primary Health Centre / Clinic Level B1 Licensed',
        stationCount: json['stationCount'] as int? ?? 3,
        observationBedCount: json['observationBedCount'] as int? ?? 6,
        capabilities: json['capabilities'] != null
            ? FacilityCapabilities.fromJson(
                Map<String, dynamic>.from(json['capabilities'] as Map))
            : const FacilityCapabilities(),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );

  FacilityType get canonicalType {
    final t = facilityType.toUpperCase();
    if (t.contains('CHPS')) return FacilityType.communityHealthPost;
    if (t.contains('CENTRE') || t.contains('CENTER'))
      return FacilityType.healthCentre;
    return FacilityType.tryFromCode(facilityType.toLowerCase()) ??
        FacilityType.healthCentre;
  }

  bool get isChps => canonicalType == FacilityType.communityHealthPost;

  String get tierDisplayName => isChps ? 'CHPS Compound' : 'Health Centre';

  String get tierAndLevelDisplayName =>
      isChps ? 'CHPS Compound' : 'Health Centre Level B1';

  String get canonicalDisplayLabel =>
      GhanaCountryProfile.instance.getFacilityDisplayLabel(canonicalType);

  String get nhisFacilityLevel =>
      isChps ? 'Level A (CHPS)' : 'Level B1 (Health Centre)';

  String get nhisConsultationCode =>
      isChps ? 'SRV-OPD-A' : 'SRV-OPD-B1';

  String get nhisConsultationDescription => isChps
      ? 'Level A Outpatient Consultation (CHPS)'
      : 'Level B1 Outpatient Consultation (Health Centre / Clinic)';

  double get nhisConsultationTariffGhs => isChps ? 12.0 : 18.0;

  String get nhisGdrgPrefix => isChps ? 'OPD-A' : 'OPD-B1';

  String get nhisFormularyLevel => isChps ? 'A' : 'all';
}
