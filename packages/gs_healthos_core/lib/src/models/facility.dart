/// Facility type, clinical scope, NHIA contract and product subscription are independent.
/// A facility classification, not a workspace permission set.  CHPS compounds
/// and maternity homes share the CHPS application family; health centres and
/// clinics share the Health Centre family.  Authorised services remain a
/// separate, facility-specific decision.
enum FacilityTier { chpsCompound, maternityHome, healthCentre, clinic }

extension FacilityTierDetails on FacilityTier {
  String get code => switch (this) {
        FacilityTier.chpsCompound => 'CHPS_COMPOUND',
        FacilityTier.maternityHome => 'MATERNITY_HOME',
        FacilityTier.healthCentre => 'HEALTH_CENTRE',
        FacilityTier.clinic => 'CLINIC',
      };

  String get label => switch (this) {
        FacilityTier.chpsCompound => 'CHPS Compound',
        FacilityTier.maternityHome => 'Maternity Home',
        FacilityTier.healthCentre => 'Health Centre',
        FacilityTier.clinic => 'Clinic',
      };

  bool get usesChpsWorkspace =>
      this == FacilityTier.chpsCompound || this == FacilityTier.maternityHome;

  static FacilityTier fromCode(String? value) => switch (value) {
        'MATERNITY_HOME' => FacilityTier.maternityHome,
        'HEALTH_CENTRE' => FacilityTier.healthCentre,
        'CLINIC' => FacilityTier.clinic,
        _ => FacilityTier.chpsCompound,
      };
}

enum CareMode { directCare, teamCare }

enum ServiceCapability {
  opd,
  triage,
  basicDiagnostics,
  dispensary,
  anc,
  delivery,
  pnc,
  familyPlanning,
  immunisation,
  cwc,
  communityOutreach,
  nhisClaimPreparation,
  ghsReporting,
  hts,
  art,
}

class FacilityProfile {
  const FacilityProfile({
    required this.id,
    required this.name,
    required this.tier,
    required this.careMode,
    required this.enabledServices,
    this.hefraLicenceVerified = false,
    this.nhiaAccreditationVerified = false,
    this.softwareEntitlementActive = false,
    this.policyVersion = 'unverified',
  });
  final String id;
  final String name;
  final FacilityTier tier;
  final CareMode careMode;
  final Set<ServiceCapability> enabledServices;
  final bool hefraLicenceVerified;
  final bool nhiaAccreditationVerified;
  final bool softwareEntitlementActive;
  final String policyVersion;

  bool hasService(ServiceCapability capability) =>
      enabledServices.contains(capability);
  bool get canCreateNhisClaimDraft =>
      hasService(ServiceCapability.nhisClaimPreparation) &&
      nhiaAccreditationVerified;

  /// Delivery is intentionally open during the current rollout. Facility
  /// service configuration and licence information are retained as metadata.
  bool get canRecordFacilityDelivery => true;
  bool get canProvideHts =>
      hasService(ServiceCapability.hts) ||
      hasService(ServiceCapability.basicDiagnostics);
  bool get canInitiateArt => hasService(ServiceCapability.art);
}
