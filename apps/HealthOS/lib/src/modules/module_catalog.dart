import '../access/module_access_policy.dart';

class EmrSubmodule {
  const EmrSubmodule({required this.key, required this.title});

  final String key;
  final String title;
}

class EmrModuleDefinition {
  const EmrModuleDefinition({
    required this.module,
    required this.title,
    this.submodules = const [],
  });

  final EmrModule module;
  final String title;
  final List<EmrSubmodule> submodules;
}

/// The navigation catalogue. New clinical services are added as submodules;
/// there is intentionally no generic top-level Screening module.
const emrModuleCatalog = <EmrModuleDefinition>[
  EmrModuleDefinition(module: EmrModule.patients, title: 'Patients'),
  EmrModuleDefinition(module: EmrModule.appointments, title: 'Appointments'),
  EmrModuleDefinition(module: EmrModule.clinicalCare, title: 'Clinical Care'),
  EmrModuleDefinition(module: EmrModule.diagnostics, title: 'Diagnostics'),
  EmrModuleDefinition(
    module: EmrModule.maternalChild,
    title: 'Maternal & Child Health',
  ),
  EmrModuleDefinition(
    module: EmrModule.communityHealth,
    title: 'Community Health',
  ),
  EmrModuleDefinition(
    module: EmrModule.hiv,
    title: 'HIV',
    submodules: [EmrSubmodule(key: 'hts', title: 'HIV')],
  ),
  EmrModuleDefinition(
    module: EmrModule.tb,
    title: 'TB',
    submodules: [EmrSubmodule(key: 'tb_screening', title: 'TB Screening')],
  ),
  EmrModuleDefinition(
    module: EmrModule.medicinesStores,
    title: 'Medicines & Stores',
  ),
  EmrModuleDefinition(module: EmrModule.nhisBilling, title: 'NHIS & Billing'),
  EmrModuleDefinition(module: EmrModule.referrals, title: 'Referrals'),
  EmrModuleDefinition(module: EmrModule.reporting, title: 'Reports'),
  EmrModuleDefinition(module: EmrModule.exchange, title: 'Exchange'),
  EmrModuleDefinition(module: EmrModule.settings, title: 'Settings'),
];
