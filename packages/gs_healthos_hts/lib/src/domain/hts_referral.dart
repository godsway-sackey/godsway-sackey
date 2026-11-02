import 'package:meta/meta.dart';

enum HtsReferralReason {
  initialReactiveRequiresCompletion,
  positiveAlgorithmRequiresIndependentVerification,
  discrepantInconclusive,
  infantVirologicalTesting,
  serviceUnavailable,
  other,
}

extension HtsReferralReasonX on HtsReferralReason {
  String get code {
    switch (this) {
      case HtsReferralReason.initialReactiveRequiresCompletion:
        return 'initial_reactive_requires_completion';
      case HtsReferralReason.positiveAlgorithmRequiresIndependentVerification:
        return 'positive_algorithm_requires_independent_verification';
      case HtsReferralReason.discrepantInconclusive:
        return 'discrepant_inconclusive';
      case HtsReferralReason.infantVirologicalTesting:
        return 'infant_virological_testing';
      case HtsReferralReason.serviceUnavailable:
        return 'service_unavailable';
      case HtsReferralReason.other:
        return 'other';
    }
  }

  String get label {
    switch (this) {
      case HtsReferralReason.initialReactiveRequiresCompletion:
        return 'Initial Reactive Screen Requires Confirmatory Testing';
      case HtsReferralReason.positiveAlgorithmRequiresIndependentVerification:
        return 'Reactive Algorithm Requires Independent Verification';
      case HtsReferralReason.discrepantInconclusive:
        return 'Discrepant / Inconclusive Result (Retest Required)';
      case HtsReferralReason.infantVirologicalTesting:
        return 'Infant Under 18 Months (Virological DNA-PCR Required)';
      case HtsReferralReason.serviceUnavailable:
        return 'Required Testing Kit / Service Currently Unavailable';
      case HtsReferralReason.other:
        return 'Other Clinical Referral Reason';
    }
  }

  static HtsReferralReason fromCode(String code) {
    for (final r in HtsReferralReason.values) {
      if (r.code == code) return r;
    }
    return HtsReferralReason.other;
  }
}

enum HtsReferralStatus {
  draft,
  sent,
  received,
  verificationPending,
  verified,
  onwardReferred,
  closed,
}

extension HtsReferralStatusX on HtsReferralStatus {
  String get code => name;

  String get label {
    switch (this) {
      case HtsReferralStatus.draft:
        return 'Draft Referral';
      case HtsReferralStatus.sent:
        return 'Sent to Receiving Facility';
      case HtsReferralStatus.received:
        return 'Received by Health Centre';
      case HtsReferralStatus.verificationPending:
        return 'Verification Encounter Pending';
      case HtsReferralStatus.verified:
        return 'Verified & Disposition Recorded';
      case HtsReferralStatus.onwardReferred:
        return 'Referred Onward (e.g. to ART Centre / PCR Lab)';
      case HtsReferralStatus.closed:
        return 'Closed & Feedback Completed';
    }
  }

  static HtsReferralStatus fromCode(String code) {
    for (final s in HtsReferralStatus.values) {
      if (s.name == code) return s;
    }
    return HtsReferralStatus.draft;
  }
}

/// Confidential clinical referral document between CHPS and Health Centre.
@immutable
class HtsConfidentialReferral {
  final String id;
  final String sourceFacilityId;
  final String sourceFacilityName;
  final String destinationFacilityId;
  final String destinationFacilityName;
  final String patientId;
  final String clientName;
  final String folderNumber;
  final String sourceEpisodeId;
  final String reason;
  final String status;
  final String? clinicalNotes;
  final String referringWorkerName;
  final DateTime createdAt;

  // Receiving Facility Independent Verification Details
  final String? receivingEpisodeId;
  final String? verificationDecision; // 'confirmed', 'not_confirmed', 'inconclusive', 'requires_more_testing'
  final String? verificationAssaySummary; // e.g., 'Verified Reactive on Standard Q and OraQuick'
  final bool careLinkageCompleted;
  final String? careFolderNumber;
  final bool onwardReferralInitiated;
  final String? onwardFacilityName;
  final String? verifiedByWorkerName;
  final DateTime? verifiedAt;
  final String? feedbackNotes;

  const HtsConfidentialReferral({
    required this.id,
    required this.sourceFacilityId,
    required this.sourceFacilityName,
    required this.destinationFacilityId,
    required this.destinationFacilityName,
    required this.patientId,
    required this.clientName,
    required this.folderNumber,
    required this.sourceEpisodeId,
    required this.reason,
    required this.status,
    this.clinicalNotes,
    required this.referringWorkerName,
    required this.createdAt,
    this.receivingEpisodeId,
    this.verificationDecision,
    this.verificationAssaySummary,
    this.careLinkageCompleted = false,
    this.careFolderNumber,
    this.onwardReferralInitiated = false,
    this.onwardFacilityName,
    this.verifiedByWorkerName,
    this.verifiedAt,
    this.feedbackNotes,
  });

  HtsConfidentialReferral copyWith({
    String? id,
    String? sourceFacilityId,
    String? sourceFacilityName,
    String? destinationFacilityId,
    String? destinationFacilityName,
    String? patientId,
    String? clientName,
    String? folderNumber,
    String? sourceEpisodeId,
    String? reason,
    String? status,
    String? clinicalNotes,
    String? referringWorkerName,
    DateTime? createdAt,
    String? receivingEpisodeId,
    String? verificationDecision,
    String? verificationAssaySummary,
    bool? careLinkageCompleted,
    String? careFolderNumber,
    bool? onwardReferralInitiated,
    String? onwardFacilityName,
    String? verifiedByWorkerName,
    DateTime? verifiedAt,
    String? feedbackNotes,
  }) {
    return HtsConfidentialReferral(
      id: id ?? this.id,
      sourceFacilityId: sourceFacilityId ?? this.sourceFacilityId,
      sourceFacilityName: sourceFacilityName ?? this.sourceFacilityName,
      destinationFacilityId:
          destinationFacilityId ?? this.destinationFacilityId,
      destinationFacilityName:
          destinationFacilityName ?? this.destinationFacilityName,
      patientId: patientId ?? this.patientId,
      clientName: clientName ?? this.clientName,
      folderNumber: folderNumber ?? this.folderNumber,
      sourceEpisodeId: sourceEpisodeId ?? this.sourceEpisodeId,
      reason: reason ?? this.reason,
      status: status ?? this.status,
      clinicalNotes: clinicalNotes ?? this.clinicalNotes,
      referringWorkerName: referringWorkerName ?? this.referringWorkerName,
      createdAt: createdAt ?? this.createdAt,
      receivingEpisodeId: receivingEpisodeId ?? this.receivingEpisodeId,
      verificationDecision:
          verificationDecision ?? this.verificationDecision,
      verificationAssaySummary:
          verificationAssaySummary ?? this.verificationAssaySummary,
      careLinkageCompleted:
          careLinkageCompleted ?? this.careLinkageCompleted,
      careFolderNumber: careFolderNumber ?? this.careFolderNumber,
      onwardReferralInitiated:
          onwardReferralInitiated ?? this.onwardReferralInitiated,
      onwardFacilityName: onwardFacilityName ?? this.onwardFacilityName,
      verifiedByWorkerName:
          verifiedByWorkerName ?? this.verifiedByWorkerName,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      feedbackNotes: feedbackNotes ?? this.feedbackNotes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceFacilityId': sourceFacilityId,
        'sourceFacilityName': sourceFacilityName,
        'destinationFacilityId': destinationFacilityId,
        'destinationFacilityName': destinationFacilityName,
        'patientId': patientId,
        'clientName': clientName,
        'folderNumber': folderNumber,
        'sourceEpisodeId': sourceEpisodeId,
        'reason': reason,
        'status': status,
        if (clinicalNotes != null) 'clinicalNotes': clinicalNotes,
        'referringWorkerName': referringWorkerName,
        'createdAt': createdAt.toIso8601String(),
        if (receivingEpisodeId != null)
          'receivingEpisodeId': receivingEpisodeId,
        if (verificationDecision != null)
          'verificationDecision': verificationDecision,
        if (verificationAssaySummary != null)
          'verificationAssaySummary': verificationAssaySummary,
        'careLinkageCompleted': careLinkageCompleted,
        if (careFolderNumber != null) 'careFolderNumber': careFolderNumber,
        'onwardReferralInitiated': onwardReferralInitiated,
        if (onwardFacilityName != null)
          'onwardFacilityName': onwardFacilityName,
        if (verifiedByWorkerName != null)
          'verifiedByWorkerName': verifiedByWorkerName,
        if (verifiedAt != null) 'verifiedAt': verifiedAt!.toIso8601String(),
        if (feedbackNotes != null) 'feedbackNotes': feedbackNotes,
      };

  factory HtsConfidentialReferral.fromJson(Map<String, dynamic> json) =>
      HtsConfidentialReferral(
        id: json['id'] as String,
        sourceFacilityId: json['sourceFacilityId'] as String,
        sourceFacilityName: json['sourceFacilityName'] as String? ?? 'CHPS Compound',
        destinationFacilityId: json['destinationFacilityId'] as String,
        destinationFacilityName:
            json['destinationFacilityName'] as String? ?? 'Health Centre',
        patientId: json['patientId'] as String,
        clientName: json['clientName'] as String,
        folderNumber: json['folderNumber'] as String,
        sourceEpisodeId: json['sourceEpisodeId'] as String,
        reason: json['reason'] as String,
        status: json['status'] as String? ?? 'sent',
        clinicalNotes: json['clinicalNotes'] as String?,
        referringWorkerName:
            json['referringWorkerName'] as String? ?? 'CHO Staff',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        receivingEpisodeId: json['receivingEpisodeId'] as String?,
        verificationDecision: json['verificationDecision'] as String?,
        verificationAssaySummary: json['verificationAssaySummary'] as String?,
        careLinkageCompleted:
            json['careLinkageCompleted'] as bool? ?? false,
        careFolderNumber: json['careFolderNumber'] as String?,
        onwardReferralInitiated:
            json['onwardReferralInitiated'] as bool? ?? false,
        onwardFacilityName: json['onwardFacilityName'] as String?,
        verifiedByWorkerName: json['verifiedByWorkerName'] as String?,
        verifiedAt: json['verifiedAt'] == null
            ? null
            : DateTime.tryParse(json['verifiedAt'] as String),
        feedbackNotes: json['feedbackNotes'] as String?,
      );
}
