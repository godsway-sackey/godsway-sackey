import 'package:gs_facility_domain/gs_facility_domain.dart';
import '../country_profile.dart';
import '../facility_label_map.dart';
import '../identifier_config.dart';
import '../reporting_config.dart';

/// Neutral international baseline country profile.
class BaseCountryProfile extends CountryProfile {
  @override
  String get countryCode => 'XX';

  @override
  String get countryName => 'Universal / International';

  @override
  String get currencyCode => 'USD';

  @override
  String get currencySymbol => '\$';

  @override
  FacilityLabelMap get facilityLabels => const FacilityLabelMap(
        labels: {
          FacilityType.hospital: 'Hospital',
          FacilityType.healthCentre: 'Health Centre',
          FacilityType.communityHealthPost: 'Community Health Post',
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
          FacilityType.communityHealthPost: 'CHP',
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
          systemUri: 'urn:oid:2.16.840.1.113883.4.1',
          name: 'National ID',
          shortCode: 'NID',
          isPrimaryNationalId: true,
        ),
      ];

  @override
  ReportingConfig get reportingConfig => const ReportingConfig(
        hmisName: 'Standard HMIS',
        standardReportingCadence: 'monthly',
      );

  @override
  List<String> get supportedLanguages => const ['en'];
}
