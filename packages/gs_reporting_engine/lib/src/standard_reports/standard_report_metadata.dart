class StandardReportMetadata {
  final String facilityName;
  final String subdistrict;
  final String district;
  final String region;
  final String month;
  final String year;
  final String zone;
  final String officerName;

  const StandardReportMetadata({
    required this.facilityName,
    required this.subdistrict,
    required this.district,
    required this.region,
    required this.month,
    required this.year,
    this.zone = '',
    this.officerName = '',
  });

  Map<String, String> toMap() => {
    'facility': facilityName,
    'subdistrict': subdistrict,
    'district': district,
    'region': region,
    'month': month,
    'year': year,
    'zone': zone,
    'officerName': officerName,
  };
}

