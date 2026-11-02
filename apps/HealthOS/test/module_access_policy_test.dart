import 'package:flutter_test/flutter_test.dart';
import 'package:health_centre_app/src/access/module_access_policy.dart';

void main() {
  const enabled = <EmrModule>{
    EmrModule.hiv,
    EmrModule.tb,
    EmrModule.reporting,
    EmrModule.settings,
  };

  group('EmrModuleAccessPolicy', () {
    test('CHPS staff receive all enabled operational modules', () {
      expect(
        EmrModuleAccessPolicy.canOpen(
          facilityTier: EmrFacilityTier.chps,
          isAdmin: false,
          facilityEnabledModules: enabled,
          assignedModules: const {},
          module: EmrModule.hiv,
        ),
        isTrue,
      );
    });

    test('settings remain administrator-only at CHPS', () {
      expect(
        EmrModuleAccessPolicy.canOpen(
          facilityTier: EmrFacilityTier.chps,
          isAdmin: false,
          facilityEnabledModules: enabled,
          assignedModules: const {EmrModule.settings},
          module: EmrModule.settings,
        ),
        isFalse,
      );
    });

    test('clinic staff need module assignment while admins retain access', () {
      expect(
        EmrModuleAccessPolicy.canOpen(
          facilityTier: EmrFacilityTier.clinic,
          isAdmin: false,
          facilityEnabledModules: enabled,
          assignedModules: const {EmrModule.tb},
          module: EmrModule.hiv,
        ),
        isFalse,
      );
      expect(
        EmrModuleAccessPolicy.canOpen(
          facilityTier: EmrFacilityTier.healthCentre,
          isAdmin: true,
          facilityEnabledModules: enabled,
          assignedModules: const {},
          module: EmrModule.hiv,
        ),
        isTrue,
      );
    });
  });
}
