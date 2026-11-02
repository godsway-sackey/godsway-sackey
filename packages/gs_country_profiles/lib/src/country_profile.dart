import 'package:gs_facility_domain/gs_facility_domain.dart';
import 'facility_label_map.dart';
import 'identifier_config.dart';
import 'reporting_config.dart';

/// Abstract country profile configuring localization, terminology,
/// identifiers, and statutory reporting parameters without code forks.
abstract class CountryProfile {
  String get countryCode; // ISO 3166-1 alpha-2, e.g. 'GH'
  String get countryName;
  String get currencyCode;
  String get currencySymbol;
  FacilityLabelMap get facilityLabels;
  List<IdentifierSystemConfig> get identifierSystems;
  ReportingConfig get reportingConfig;
  List<String> get supportedLanguages;

  String getFacilityDisplayLabel(FacilityType type) =>
      facilityLabels.getDisplayLabel(type);

  String getFacilityShortCode(FacilityType type) =>
      facilityLabels.getShortCode(type);

  IdentifierSystemConfig? get primaryNationalId => identifierSystems
      .where((s) => s.isPrimaryNationalId)
      .firstOrNull;

  IdentifierSystemConfig? get primaryInsuranceId => identifierSystems
      .where((s) => s.isInsuranceId)
      .firstOrNull;
}
