/// Provenance metadata tracking record source, practitioner/recorder, facility, and audit info.
class ProvenanceMetadata {
  final String sourceFacilityId;
  final String recordedByUserId;
  final DateTime recordedAt;
  final String sourceAppName;
  final String appVersion;
  final String? signature;
  final String? method;
  final bool isFacilityVerified;

  const ProvenanceMetadata({
    required this.sourceFacilityId,
    required this.recordedByUserId,
    required this.recordedAt,
    this.sourceAppName = 'myHealth',
    this.appVersion = '1.0.0',
    this.signature,
    this.method,
    this.isFacilityVerified = false,
  });

  Map<String, dynamic> toJson() => {
        'sourceFacilityId': sourceFacilityId,
        'recordedByUserId': recordedByUserId,
        'recordedAt': recordedAt.toUtc().toIso8601String(),
        'sourceAppName': sourceAppName,
        'appVersion': appVersion,
        if (signature != null) 'signature': signature,
        if (method != null) 'method': method,
        'isFacilityVerified': isFacilityVerified,
      };

  factory ProvenanceMetadata.fromJson(Map<String, dynamic> json) =>
      ProvenanceMetadata(
        sourceFacilityId: json['sourceFacilityId'] as String? ??
            json['facilityId'] as String? ??
            'UNKNOWN',
        recordedByUserId: json['recordedByUserId'] as String? ??
            json['userId'] as String? ??
            'SYSTEM',
        recordedAt: DateTime.tryParse(json['recordedAt']?.toString() ?? '')
                ?.toUtc() ??
            DateTime.tryParse(json['timestamp']?.toString() ?? '')?.toUtc() ??
            DateTime.now().toUtc(),
        sourceAppName: json['sourceAppName'] as String? ??
            json['sourceApp'] as String? ??
            'myHealth',
        appVersion: json['appVersion'] as String? ?? '1.0.0',
        signature: json['signature'] as String?,
        method: json['method'] as String?,
        isFacilityVerified: json['isFacilityVerified'] as bool? ?? false,
      );
}
