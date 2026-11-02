import 'package:gs_facility_domain/gs_facility_domain.dart';

/// Mapping of canonical care-delivery facility types to country-specific display labels and acronyms.
class FacilityLabelMap {
  final Map<FacilityType, String> labels;
  final Map<FacilityType, String> acronyms;

  const FacilityLabelMap({
    required this.labels,
    this.acronyms = const {},
  });

  String getDisplayLabel(FacilityType type) {
    return labels[type] ?? type.universalLabel;
  }

  String getShortCode(FacilityType type) {
    return acronyms[type] ?? getDisplayLabel(type);
  }
}
