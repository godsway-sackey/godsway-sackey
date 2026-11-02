import 'package:gs_facility_domain/gs_facility_domain.dart';
import '../country_profile.dart';
import '../facility_label_map.dart';
import '../identifier_config.dart';
import '../reporting_config.dart';

/// Ghana (GH) Country Profile.
/// Maps community_health_post to CHPS, integrates Ghana Card and NHIS schemes,
/// and configures DHIMS2 statutory reporting.
class GhanaCountryProfile extends CountryProfile {
  static final GhanaCountryProfile instance = GhanaCountryProfile();

  @override
  String get countryCode => 'GH';

  @override
  String get countryName => 'Ghana';

  @override
  String get currencyCode => 'GHS';

  @override
  String get currencySymbol => 'GH₵';

  @override
  FacilityLabelMap get facilityLabels => const FacilityLabelMap(
    labels: {
      FacilityType.hospital: 'Hospital',
      FacilityType.healthCentre: 'Health Centre',
      FacilityType.communityHealthPost: 'CHPS',
      FacilityType.clinic: 'Clinic',
      FacilityType.polyclinic: 'Polyclinic',
      FacilityType.maternityHome: 'Maternity Home',
      FacilityType.nursingHome: 'Nursing Home',
      FacilityType.retailPharmacy: 'Retail Pharmacy',
      FacilityType.wholesalePharmacy: 'Wholesale Pharmacy',
      FacilityType.otcMedicineSeller: 'OTCMS',
      FacilityType.medicalLaboratory: 'Medical Laboratory',
      FacilityType.imagingCentre: 'Imaging Centre',
      FacilityType.diagnosticCentre: 'Diagnostic Centre',
    },
    acronyms: {
      FacilityType.hospital: 'HOSP',
      FacilityType.healthCentre: 'HC',
      FacilityType.communityHealthPost: 'CHPS',
      FacilityType.clinic: 'CLN',
      FacilityType.polyclinic: 'POLY',
      FacilityType.maternityHome: 'MH',
      FacilityType.nursingHome: 'NH',
      FacilityType.retailPharmacy: 'PHARM-R',
      FacilityType.wholesalePharmacy: 'PHARM-W',
      FacilityType.otcMedicineSeller: 'OTCMS',
      FacilityType.medicalLaboratory: 'LAB',
      FacilityType.imagingCentre: 'IMG',
      FacilityType.diagnosticCentre: 'DC',
    },
  );

  @override
  List<IdentifierSystemConfig> get identifierSystems => const [
    IdentifierSystemConfig(
      systemUri: 'https://nia.gov.gh/identity/ghana-card',
      name: 'Ghana Card',
      shortCode: 'GHA-CARD',
      regexPattern: r'^GHA-\d{9}-\d$',
      isPrimaryNationalId: true,
    ),
    IdentifierSystemConfig(
      systemUri: 'https://nhis.gov.gh/membership/number',
      name: 'NHIS Membership Number',
      shortCode: 'NHIS',
      regexPattern: r'^(?:NHIS-)?\d{8,10}$',
      isInsuranceId: true,
    ),
  ];

  bool isValidGhanaCard(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    return primaryNationalId?.isValid(value.trim()) ?? false;
  }

  bool isValidNhis(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    return primaryInsuranceId?.isValid(value.trim()) ?? false;
  }

  @override
  ReportingConfig get reportingConfig => const ReportingConfig(
    hmisName: 'DHIMS2',
    standardReportingCadence: 'monthly',
    statutoryReportCodes: {
      'OPD': 'DHIMS2-FORM-OPD-MONTHLY',
      'MCH': 'DHIMS2-FORM-MCH-MONTHLY',
      'STOCK': 'DHIMS2-FORM-COMMODITY-MONTHLY',
    },
  );

  @override
  List<String> get supportedLanguages => const ['en', 'ak', 'ga', 'ee'];
}
