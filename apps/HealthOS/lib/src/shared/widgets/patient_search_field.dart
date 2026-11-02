import 'package:flutter/material.dart';
import 'package:health_centre_app/gs_healthos_ui.dart';

import '../../features/patients/domain/patient.dart';

/// Shared offline-first patient picker. Never auto-selects the first patient.
/// All facility workspaces use the same widget as OPD.
class PatientSearchField extends StatelessWidget {
  final List<Patient> patients;
  final Patient? selectedPatient;
  final ValueChanged<Patient> onSelected;
  final String label;

  const PatientSearchField({
    super.key,
    required this.patients,
    required this.selectedPatient,
    required this.onSelected,
    this.label = 'Select registered patient *',
  });

  @override
  Widget build(BuildContext context) {
    return HealthOsSearchPicker<Patient>(
      items: patients,
      selected: selectedPatient,
      onSelected: onSelected,
      label: label,
      idOf: (p) => p.id,
      titleOf: (p) => p.fullName,
      subtitleOf: (p) => '${p.folderNumber} • ${p.formattedAge} • ${p.sex}',
      searchTextOf: (p) => [
        p.fullName,
        p.folderNumber,
        p.phone ?? '',
        p.community ?? '',
        p.nhisNumber ?? '',
      ].join(' '),
    );
  }
}
