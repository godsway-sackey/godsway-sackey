import 'package:gs_ui/gs_ui.dart';
import '../data/models.dart';

/// Derives an age for display/export without changing legacy patient storage.
/// Exact DOB takes precedence even if an older record also has estimatedAge.
class PatientAge {
  const PatientAge._();

  static int? years(Patient patient, {DateTime? asOf}) {
    if (patient.dob != null) {
      return GsDate.ageInYears(patient.dob, asOf: asOf);
    }
    final estimate = patient.estimatedAge;
    return estimate != null && estimate >= 0 && estimate <= 120
        ? estimate
        : null;
  }

  static String display(Patient patient, {DateTime? asOf}) {
    final age = years(patient, asOf: asOf);
    if (age == null) return 'Unknown';
    return patient.dob == null ? 'Est. $age yrs' : '$age yrs';
  }
}
