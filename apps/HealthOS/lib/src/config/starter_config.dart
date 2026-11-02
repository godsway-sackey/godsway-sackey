import 'package:health_centre_app/gs_healthos_core.dart';

/// Fictional evaluation facility; NOT a HeFRA licence or an NHIA credential.
const evaluationFacility = FacilityProfile(
  id: 'health-centre-evaluation-only',
  name: 'Health Centre Evaluation — TEST',
  tier: FacilityTier.healthCentre,
  careMode: CareMode.directCare,
  // Synthetic OPD, ANC and FP evaluation only. No automatically granted prescribing,
  // delivery, diagnostics, NHIS or external reporting permissions.
  enabledServices: {
    ServiceCapability.opd,
    ServiceCapability.anc,
    ServiceCapability.familyPlanning,
    ServiceCapability.hts,
  },
);
