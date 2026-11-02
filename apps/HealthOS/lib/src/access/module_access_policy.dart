/// The facility tier controls the assignment rule, while facility capability
/// controls whether a service can be used at all. This policy only answers
/// whether a user may open a module; clinical actions need their own guards.
enum EmrFacilityTier { chps, clinic, healthCentre }

enum EmrModule {
  patients,
  appointments,
  clinicalCare,
  diagnostics,
  maternalChild,
  communityHealth,
  hiv,
  tb,
  medicinesStores,
  nhisBilling,
  referrals,
  reporting,
  exchange,
  settings,
}

class EmrModuleAccessPolicy {
  const EmrModuleAccessPolicy._();

  /// A CHPS worker has access to every enabled operational module. Clinics
  /// and health centres require an administrator assignment. Settings are
  /// administrator-only for every tier and cannot be granted by assignment.
  static bool canOpen({
    required EmrFacilityTier facilityTier,
    required bool isAdmin,
    required Set<EmrModule> facilityEnabledModules,
    required Set<EmrModule> assignedModules,
    required EmrModule module,
  }) {
    if (!facilityEnabledModules.contains(module)) return false;
    if (module == EmrModule.settings) return isAdmin;
    if (facilityTier == EmrFacilityTier.chps) return true;
    return isAdmin || assignedModules.contains(module);
  }
}
