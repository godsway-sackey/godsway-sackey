/// Authoritative source-coded options from October 2025 Excel workbook
/// (Operations sheet and Register SOP).
class HtsOperationCodes {
  HtsOperationCodes._();

  static const List<String> maritalStatus = [
    '1 Married',
    '2 Single',
    '3 Divorced',
    '4 Separated',
    '5 Widow(er)',
    '6 Cohabiting',
    '9 Others (Specify)',
  ];

  static const List<String> entryPoint = [
    '1 HIV Self Testing',
    '2 Diagnostic Testing',
    '3 Client Initiated',
    '4 Provider Initiated',
    '9 Others (Specify)',
  ];

  static const List<String> serviceLocation = [
    '1 Health Facility',
    '2 Community',
  ];

  static const List<String> testingPoint = [
    '1  OPD',
    '2  IPD',
    '3 CWC',
    '4  FP',
    '5  ART',
    '6  Lab',
    '7  Community',
    '9  Others (Specify)',
  ];

  static const List<String> testingModality = [
    '1  OPD',
    '2  IPD',
    '3 CWC',
    '4  FP',
    '5  ART',
    '6  Lab',
    '7  STI',
    '8  Adolescent',
    '9  TB',
    '10 Accident & Emer',
    '11 Index',
    '12 Nutrition',
    '13 Paediatric',
    '14 SNS',
    '15 Mobile',
    '16 Others',
  ];

  static const List<String> clientCategory = [
    '1  General POP',
    '2  Partner of Index Client',
    '3  Child of Index Client',
    '4  STI Client (STI)',
    '5  High Risk Client (Men in  uniform, Long distance drivers)',
    '6  MSM',
    '7  FSW',
    '8  Prisoners',
    '9  PWID',
    '10 TB Patients (TB)',
    '11 Other Population (Specify)',
  ];

  static const List<String> assayResultOptions = [
    'REACTIVE',
    'NON_REACTIVE',
    'INVALID',
  ];

  static const List<String> hivType = [
    '1  HIV 1',
    '2  HIV 2',
    '3  HIV 1 & 2',
    'Not Applicable',
  ];

  static const List<String> preventionServiceType = [
    '1 Counselling',
    '2 Condom',
    '3 STI screening',
    '4 PrEP',
    '5 Cervical Cancer Screening',
    '6 PEP',
    '7 Hep B Vaccination',
    '9 Others (Specify)',
  ];

  static const List<String> organisation = [
    '1  Health Facility',
    '2  Others (Specify)',
  ];

  /// Standard default test kit configurations per national guidelines
  static const String assay1DefaultKit = 'Standard Q HIV 1/2';
  static const String assay1AlternateKit = 'First Response HIV 1-2.0';
  static const String assay2DefaultKit = 'OraQuick HIV Rapid';
  static const String assay3DefaultKit = 'Abbott / SD Bioline HIV 1/2 3.0';

  static const List<String> specimenTypes = [
    'Capillary whole blood (Finger-prick)',
    'Venous whole blood',
    'Serum / Plasma',
    'Oral fluid',
  ];

  static const List<String> maritalStatusOptions = maritalStatus;
  static const List<String> entryPointOptions = entryPoint;
  static const List<String> testingPointOptions = testingPoint;
  static const List<String> testingModalityOptions = testingModality;
  static const List<String> clientCategoryOptions = clientCategory;
  static const List<String> hivTypeOptions = hivType;
  static const List<String> preventionServiceOptions = preventionServiceType;
}
