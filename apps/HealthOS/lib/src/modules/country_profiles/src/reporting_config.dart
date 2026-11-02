/// Configuration for national health management information system (HMIS) reporting.
class ReportingConfig {
  final String hmisName; // e.g. DHIMS2, DHIS2, National HMIS
  final String standardReportingCadence; // monthly, quarterly
  final Map<String, String> statutoryReportCodes;

  const ReportingConfig({
    required this.hmisName,
    this.standardReportingCadence = 'monthly',
    this.statutoryReportCodes = const {},
  });
}
