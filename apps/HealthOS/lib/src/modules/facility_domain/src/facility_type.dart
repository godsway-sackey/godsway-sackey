/// Canonical care-delivery and service facility types aligned with national regulatory standards.
/// Administrative bodies (districts, regions) use [HealthNetwork].
enum FacilityType {
  hospital('hospital', 'Hospital'),
  healthCentre('health_centre', 'Health Centre'),
  communityHealthPost('community_health_post', 'Community Health Post'),
  clinic('clinic', 'Clinic'),
  polyclinic('polyclinic', 'Polyclinic'),
  maternityHome('maternity_home', 'Maternity Home'),
  nursingHome('nursing_home', 'Nursing Home'),
  retailPharmacy('retail_pharmacy', 'Retail Pharmacy'),
  wholesalePharmacy('wholesale_pharmacy', 'Wholesale Pharmacy'),
  otcMedicineSeller('otc_medicine_seller', 'Over The Counter Medicine Seller'),
  medicalLaboratory('medical_laboratory', 'Medical Laboratory'),
  imagingCentre('imaging_centre', 'Imaging Centre'),
  diagnosticCentre('diagnostic_centre', 'Diagnostic Centre');

  final String code;
  final String universalLabel;

  const FacilityType(this.code, this.universalLabel);

  static FacilityType fromCode(String code) {
    for (final type in FacilityType.values) {
      if (type.code == code) return type;
    }
    throw ArgumentError('Invalid canonical facility type code: $code');
  }

  static FacilityType? tryFromCode(String? code) {
    if (code == null) return null;
    for (final type in FacilityType.values) {
      if (type.code == code) return type;
    }
    return null;
  }
}
