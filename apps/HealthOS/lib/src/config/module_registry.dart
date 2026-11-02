import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_core.dart';

class HealthCentreModule {
  const HealthCentreModule({
    required this.key, required this.title, required this.summary,
    required this.icon, this.capability,
  });
  final String key;
  final String title;
  final String summary;
  final IconData icon;
  final ServiceCapability? capability;
}

/// Functional domains are independent modules. A service being listed does
/// NOT mean it is licensed, staffed, implemented or available for clinical use.
const healthCentreModules = <HealthCentreModule>[
  HealthCentreModule(key: 'opd', title: 'General Clinical Care',
    summary: 'Direct or team-based OPD, patient records and encounters',
    icon: Icons.medical_services_outlined, capability: ServiceCapability.opd),
  HealthCentreModule(key: 'maternal_child', title: 'Maternal & Child Health',
    summary: 'ANC, eligible delivery, PNC, FP, CWC and EPI',
    icon: Icons.child_care_outlined, capability: ServiceCapability.anc),
  HealthCentreModule(key: 'hts', title: 'HIV',
    summary: 'Standard Q/OraQuick/Abbott serial testing, HTC register and returns',
    icon: Icons.bloodtype_outlined, capability: ServiceCapability.hts),
  HealthCentreModule(key: 'diagnostics', title: 'Diagnostics',
    summary: 'Facility-authorised tests, orders and results',
    icon: Icons.biotech_outlined, capability: ServiceCapability.basicDiagnostics),
  HealthCentreModule(key: 'medicines_stores', title: 'Medicines & Stores',
    summary: 'Prescriptions, authorised dispensing, stock and commodities',
    icon: Icons.inventory_2_outlined, capability: ServiceCapability.dispensary),
  HealthCentreModule(key: 'nhis_billing', title: 'NHIS & Billing',
    summary: 'Eligibility evidence, claim drafts and payments',
    icon: Icons.receipt_long_outlined, capability: ServiceCapability.nhisClaimPreparation),
  HealthCentreModule(key: 'reports', title: 'Registers & Reports',
    summary: 'Source registers and verified GHS reporting drafts',
    icon: Icons.summarize_outlined, capability: ServiceCapability.ghsReporting),
];
