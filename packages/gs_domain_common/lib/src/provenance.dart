/// Immutable provenance metadata tracking source facility, user, device, and timestamp.
class ProvenanceMetadata {
  final String sourceFacilityId;
  final String recordedByUserId;
  final DateTime recordedAt;
  final String? sourceDeviceId;
  final String? sourceAppName;
  final String? appVersion;
  final String? signature;

  const ProvenanceMetadata({
    required this.sourceFacilityId,
    required this.recordedByUserId,
    required this.recordedAt,
    this.sourceDeviceId,
    this.sourceAppName,
    this.appVersion,
    this.signature,
  });

  Map<String, dynamic> toJson() => {
        'sourceFacilityId': sourceFacilityId,
        'recordedByUserId': recordedByUserId,
        'recordedAt': recordedAt.toUtc().toIso8601String(),
        if (sourceDeviceId != null) 'sourceDeviceId': sourceDeviceId,
        if (sourceAppName != null) 'sourceAppName': sourceAppName,
        if (appVersion != null) 'appVersion': appVersion,
        if (signature != null) 'signature': signature,
      };

  factory ProvenanceMetadata.fromJson(Map<String, dynamic> json) {
    return ProvenanceMetadata(
      sourceFacilityId: json['sourceFacilityId'] as String,
      recordedByUserId: json['recordedByUserId'] as String,
      recordedAt: DateTime.parse(json['recordedAt'] as String).toUtc(),
      sourceDeviceId: json['sourceDeviceId'] as String?,
      sourceAppName: json['sourceAppName'] as String?,
      appVersion: json['appVersion'] as String?,
      signature: json['signature'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProvenanceMetadata &&
          runtimeType == other.runtimeType &&
          sourceFacilityId == other.sourceFacilityId &&
          recordedByUserId == other.recordedByUserId &&
          recordedAt.isAtSameMomentAs(other.recordedAt) &&
          sourceDeviceId == other.sourceDeviceId &&
          sourceAppName == other.sourceAppName &&
          appVersion == other.appVersion &&
          signature == other.signature;

  @override
  int get hashCode => Object.hash(
        sourceFacilityId,
        recordedByUserId,
        recordedAt.millisecondsSinceEpoch,
        sourceDeviceId,
        sourceAppName,
        appVersion,
        signature,
      );
}
