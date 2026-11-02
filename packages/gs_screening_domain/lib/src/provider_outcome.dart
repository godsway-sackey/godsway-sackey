import 'package:gs_domain_common/gs_domain_common.dart';
import 'package:gs_facility_domain/gs_facility_domain.dart';

/// Clinical provider evaluation, outcome summary, and referral decision.
class ProviderOutcome {
  final String assessment;
  final bool requiresReferral;
  final EntityId? referralFacilityId;
  final FacilityType? referralFacilityType;
  final String? referralReason;
  final String? clinicalNotes;

  const ProviderOutcome({
    required this.assessment,
    this.requiresReferral = false,
    this.referralFacilityId,
    this.referralFacilityType,
    this.referralReason,
    this.clinicalNotes,
  });

  Map<String, dynamic> toJson() => {
        'assessment': assessment,
        'requiresReferral': requiresReferral,
        if (referralFacilityId != null)
          'referralFacilityId': referralFacilityId!.value,
        if (referralFacilityType != null)
          'referralFacilityType': referralFacilityType!.code,
        if (referralReason != null) 'referralReason': referralReason,
        if (clinicalNotes != null) 'clinicalNotes': clinicalNotes,
      };

  factory ProviderOutcome.fromJson(Map<String, dynamic> json) {
    return ProviderOutcome(
      assessment: json['assessment'] as String,
      requiresReferral: json['requiresReferral'] as bool? ?? false,
      referralFacilityId: json['referralFacilityId'] != null
          ? EntityId(json['referralFacilityId'] as String)
          : null,
      referralFacilityType:
          FacilityType.tryFromCode(json['referralFacilityType'] as String?),
      referralReason: json['referralReason'] as String?,
      clinicalNotes: json['clinicalNotes'] as String?,
    );
  }
}
