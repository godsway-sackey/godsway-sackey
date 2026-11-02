import 'package:health_centre_app/gs_healthos_core.dart';

class ServiceCapabilityItem {
  final ServiceCapability capability;
  final String code;
  final String label;
  final String description;
  final bool isDefaultEnabledForChps;
  final bool isDefaultEnabledForHealthCentre;
  final bool requiresHeFraVerification;
  final bool isRestricted;

  const ServiceCapabilityItem({
    required this.capability,
    required this.code,
    required this.label,
    required this.description,
    this.isDefaultEnabledForChps = true,
    this.isDefaultEnabledForHealthCentre = true,
    this.requiresHeFraVerification = false,
    this.isRestricted = false,
  });
}

class ServiceCapabilityCatalog {
  static const List<ServiceCapabilityItem> items = [
    ServiceCapabilityItem(
      capability: ServiceCapability.opd,
      code: 'opd',
      label: 'General OPD & Triage',
      description:
          'Outpatient consultation, vitals triage and basic patient care.',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: true,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.anc,
      code: 'anc',
      label: 'Antenatal Care (ANC)',
      description:
          'Maternal health surveillance, gestation monitoring, and iron/folate supplementation.',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: true,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.pnc,
      code: 'pnc',
      label: 'Postnatal Care (PNC)',
      description: 'Postpartum mother and newborn wellness evaluations.',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: true,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.familyPlanning,
      code: 'familyPlanning',
      label: 'Family Planning (FP)',
      description:
          'Reproductive health counseling, oral contraceptives, injectables and implants.',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: true,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.immunisation,
      code: 'immunisation',
      label: 'EPI & Child Welfare (CWC)',
      description: 'Expanded programme on immunisation and growth monitoring.',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: true,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.communityOutreach,
      code: 'communityOutreach',
      label: 'Community Outreach & CHPS Zone',
      description:
          'Home visits, school health, community health committee meetings and outreach camps.',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: false,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.basicDiagnostics,
      code: 'basicDiagnostics',
      label: 'Diagnostics & POCT',
      description:
          'Point-of-care rapid testing (RDT Malaria, Urine test, Blood glucose, Hemoglobin).',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: true,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.dispensary,
      code: 'dispensary',
      label: 'Dispensary & Essential Stock',
      description:
          'Dispensing Level A / Level B1 essential medicines and supply tracking.',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: true,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.delivery,
      code: 'delivery',
      label: 'Facility Delivery & Maternity',
      description: 'Labour, delivery, newborn and immediate postnatal care.',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: true,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.nhisClaimPreparation,
      code: 'nhisClaimPreparation',
      label: 'NHIS Electronic Claim Preparation',
      description:
          'Internal OPD tariff and medicine claim batching according to NHIA rules.',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: true,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.ghsReporting,
      code: 'ghsReporting',
      label: 'GHS Monthly Returns & Registers',
      description:
          'Automated extraction of Form A, Midwives Monthly Returns, and EPI Registers.',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: true,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.hts,
      code: 'hts',
      label: 'HIV Services',
      description:
          'Provider- and client-initiated rapid HIV screening, serial testing algorithm, and care linkage.',
      isDefaultEnabledForChps: true,
      isDefaultEnabledForHealthCentre: true,
    ),
    ServiceCapabilityItem(
      capability: ServiceCapability.art,
      code: 'art',
      label: 'Anti-Retroviral Therapy (ART)',
      description:
          'Clinical HIV care, ART initiation and viral load monitoring. Requires designated ART accreditation.',
      isDefaultEnabledForChps: false,
      isDefaultEnabledForHealthCentre: false,
      requiresHeFraVerification: true,
      isRestricted: true,
    ),
  ];

  static Set<ServiceCapability> defaultCapabilitiesFor(FacilityTier tier) {
    final result = <ServiceCapability>{};
    for (final item in items) {
      if (tier.usesChpsWorkspace && item.isDefaultEnabledForChps) {
        result.add(item.capability);
      } else if (!tier.usesChpsWorkspace &&
          item.isDefaultEnabledForHealthCentre) {
        result.add(item.capability);
      }
    }
    return result;
  }
}
