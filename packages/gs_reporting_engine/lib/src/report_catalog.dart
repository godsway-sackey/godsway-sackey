enum ReportCategory { register, statutoryReturn, surveillance, claims }

enum ReportFrequency { continuous, weekly, monthly }

class ReportDefinition {
  const ReportDefinition({
    required this.id,
    required this.title,
    required this.formCode,
    required this.category,
    required this.frequency,
    required this.description,
  });

  final String id;
  final String title;
  final String formCode;
  final ReportCategory category;
  final ReportFrequency frequency;
  final String description;
}

/// Shared report/navigation definitions derived from the current ClinicOS
/// catalogue. Definitions do not imply that an app has the source-event model
/// or facility authorisation required to generate the report.
abstract final class HealthReportingCatalog {
  static const entries = <ReportDefinition>[
    ReportDefinition(
      id: 'opd_register',
      title: 'OPD Attendance Register',
      formCode: 'REG-OPD-01',
      category: ReportCategory.register,
      frequency: ReportFrequency.continuous,
      description: 'Daily outpatient attendance line list.',
    ),
    ReportDefinition(
      id: 'consulting_register',
      title: 'Consulting Room Register',
      formCode: 'REG-OPD-02',
      category: ReportCategory.register,
      frequency: ReportFrequency.continuous,
      description: 'Consultation source register.',
    ),
    ReportDefinition(
      id: 'fp_register',
      title: 'Family Planning Register',
      formCode: 'GHS-FP-REG',
      category: ReportCategory.register,
      frequency: ReportFrequency.continuous,
      description: 'Family planning client and service register.',
    ),
    ReportDefinition(
      id: 'htc_register',
      title: 'HIV Testing & Counselling (HTC) Register',
      formCode: 'GHS-NASCP-HTC-REG',
      category: ReportCategory.register,
      frequency: ReportFrequency.continuous,
      description:
          'National 28-column HIV testing and counselling client register.',
    ),
    ReportDefinition(
      id: 'outpatient_statement',
      title: 'Statement of Outpatient Attendance',
      formCode: 'GHS-DHIMS2-ATT-01',
      category: ReportCategory.statutoryReturn,
      frequency: ReportFrequency.monthly,
      description: 'Monthly new/old and insured/non-insured attendance.',
    ),
    ReportDefinition(
      id: 'monthly_morbidity',
      title: 'Monthly Outpatient Morbidity Return',
      formCode: 'GHS-DHIMS2-MOB-01',
      category: ReportCategory.statutoryReturn,
      frequency: ReportFrequency.monthly,
      description: 'Monthly OPD morbidity return.',
    ),
    ReportDefinition(
      id: 'idsr_weekly',
      title: 'IDSR Weekly Epidemic-Prone Diseases Return',
      formCode: 'IDSR-W01',
      category: ReportCategory.surveillance,
      frequency: ReportFrequency.weekly,
      description: 'Weekly epidemic-prone disease surveillance.',
    ),
    ReportDefinition(
      id: 'idsr_monthly',
      title: 'Monthly IDSR Report',
      formCode: 'IDSR-M01',
      category: ReportCategory.surveillance,
      frequency: ReportFrequency.monthly,
      description: 'Monthly notifiable diseases and events.',
    ),
    ReportDefinition(
      id: 'midwives_form_a',
      title: 'Monthly Midwives Returns (Form A)',
      formCode: 'GHS-MCH-FORMA',
      category: ReportCategory.statutoryReturn,
      frequency: ReportFrequency.monthly,
      description: 'Maternal and newborn monthly return.',
    ),
    ReportDefinition(
      id: 'epi_monthly',
      title: 'Monthly Vaccination Report',
      formCode: 'GHS-EPI-M01',
      category: ReportCategory.statutoryReturn,
      frequency: ReportFrequency.monthly,
      description: 'Expanded Programme on Immunisation return.',
    ),
    ReportDefinition(
      id: 'nutrition_child_health_monthly',
      title: 'Monthly Nutrition and Child Health Report',
      formCode: 'GHS-NCH-M01',
      category: ReportCategory.statutoryReturn,
      frequency: ReportFrequency.monthly,
      description: 'Child welfare, growth-monitoring and nutrition return.',
    ),
    ReportDefinition(
      id: 'fp_form_b',
      title: 'Family Planning Returns (Form B)',
      formCode: 'GHS-FP-FORMB',
      category: ReportCategory.statutoryReturn,
      frequency: ReportFrequency.monthly,
      description: 'Family planning commodity return.',
    ),
    ReportDefinition(
      id: 'fp_form_b2',
      title: 'Family Planning Service Statistics (Form B2)',
      formCode: 'GHS-FP-FORMB2',
      category: ReportCategory.statutoryReturn,
      frequency: ReportFrequency.monthly,
      description: 'Family planning service statistics.',
    ),
    ReportDefinition(
      id: 'nmcp_malaria_monthly',
      title: 'Monthly Malaria Data Returns',
      formCode: 'GHS-NMCP-M01',
      category: ReportCategory.statutoryReturn,
      frequency: ReportFrequency.monthly,
      description: 'National Malaria Control Programme monthly malaria return.',
    ),
    ReportDefinition(
      id: 'health_promotion_monthly',
      title: 'Monthly Health Promotion Activities Return',
      formCode: 'GHS-HP-M01',
      category: ReportCategory.statutoryReturn,
      frequency: ReportFrequency.monthly,
      description:
          'Monthly health worker return for health promotion activities.',
    ),
    ReportDefinition(
      id: 'htc_monthly_summary',
      title: 'HIV Testing and Counselling (HTC) Monthly Returns',
      formCode: 'GHS-NASCP-HTC-01',
      category: ReportCategory.statutoryReturn,
      frequency: ReportFrequency.monthly,
      description:
          'National AIDS/STI Control Programme HTC monthly summary return (October 2025).',
    ),
    ReportDefinition(
      id: 'ntd_monthly',
      title: 'Monthly NTD Report',
      formCode: 'GHS-NTD-M01',
      category: ReportCategory.statutoryReturn,
      frequency: ReportFrequency.monthly,
      description:
          'Neglected Tropical Diseases (NTDs) monthly reporting form.',
    ),
    ReportDefinition(
      id: 'nhis_claims',
      title: 'NHIS Claims Batch',
      formCode: 'NHIS-CLAIMS',
      category: ReportCategory.claims,
      frequency: ReportFrequency.monthly,
      description: 'Internal claim draft and submission line list.',
    ),
  ];

  /// Registers are navigated from the Registers workspace, never mixed into
  /// the statutory Reports Home card grid.
  static Iterable<ReportDefinition> get registers =>
      entries.where((entry) => entry.category == ReportCategory.register);

  static Iterable<ReportDefinition> get reports =>
      entries.where((entry) => entry.category != ReportCategory.register);
}
