/// Operational environment for HealthOS deployment.
enum OperationalEnvironment {
  /// Development, feature evaluation, automated testing, and frontline staff training
  /// using isolated synthetic records and fictional patients.
  syntheticEvaluation,

  /// Genuine patient care in accredited live health facilities with verified security,
  /// encryption key provisioning, and regulatory approvals.
  approvedClinicalOperation,
}

/// Regulatory approval status for an external institutional dependency.
enum GovernanceApprovalStatus {
  pendingHumanApproval,
  submittedAwaitingInspection,
  verifiedApproved,
  rejectedOrRevoked,
}

/// An external governance or regulatory dependency requiring human institutional sign-off.
class GovernanceDependencyRequirement {
  final String id;
  final String title;
  final String governingBody;
  final String evidenceRequired;
  final GovernanceApprovalStatus status;
  final String? evidenceReference;
  final DateTime? verifiedAt;

  const GovernanceDependencyRequirement({
    required this.id,
    required this.title,
    required this.governingBody,
    required this.evidenceRequired,
    this.status = GovernanceApprovalStatus.pendingHumanApproval,
    this.evidenceReference,
    this.verifiedAt,
  });

  bool get isApproved => status == GovernanceApprovalStatus.verifiedApproved;

  GovernanceDependencyRequirement copyWith({
    String? id,
    String? title,
    String? governingBody,
    String? evidenceRequired,
    GovernanceApprovalStatus? status,
    String? evidenceReference,
    DateTime? verifiedAt,
  }) {
    return GovernanceDependencyRequirement(
      id: id ?? this.id,
      title: title ?? this.title,
      governingBody: governingBody ?? this.governingBody,
      evidenceRequired: evidenceRequired ?? this.evidenceRequired,
      status: status ?? this.status,
      evidenceReference: evidenceReference ?? this.evidenceReference,
      verifiedAt: verifiedAt ?? this.verifiedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'governingBody': governingBody,
        'evidenceRequired': evidenceRequired,
        'status': status.name,
        if (evidenceReference != null) 'evidenceReference': evidenceReference,
        if (verifiedAt != null) 'verifiedAt': verifiedAt!.toUtc().toIso8601String(),
      };

  factory GovernanceDependencyRequirement.fromJson(Map<String, dynamic> json) {
    return GovernanceDependencyRequirement(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      governingBody: json['governingBody'] as String? ?? '',
      evidenceRequired: json['evidenceRequired'] as String? ?? '',
      status: GovernanceApprovalStatus.values.firstWhere(
        (s) => s.name == (json['status'] as String? ?? ''),
        orElse: () => GovernanceApprovalStatus.pendingHumanApproval,
      ),
      evidenceReference: json['evidenceReference'] as String?,
      verifiedAt: json['verifiedAt'] == null
          ? null
          : DateTime.tryParse(json['verifiedAt'] as String? ?? '')?.toUtc(),
    );
  }
}

/// Configurable software-level facility clinical capabilities (Level A/B1/HeFRA).
class FacilityCapabilitySettings {
  final bool opdConsultation;
  final bool diagnosticsLab;
  final bool pharmacyDispensing;
  final bool maternalHealthAncPnc;
  final bool deliveryEmonc;
  final bool childHealthEpi;
  final bool nhisClaimsSubmission;

  const FacilityCapabilitySettings({
    this.opdConsultation = true,
    this.diagnosticsLab = true,
    this.pharmacyDispensing = true,
    this.maternalHealthAncPnc = true,
    this.deliveryEmonc = false,
    this.childHealthEpi = true,
    this.nhisClaimsSubmission = true,
  });

  Map<String, dynamic> toJson() => {
        'opdConsultation': opdConsultation,
        'diagnosticsLab': diagnosticsLab,
        'pharmacyDispensing': pharmacyDispensing,
        'maternalHealthAncPnc': maternalHealthAncPnc,
        'deliveryEmonc': deliveryEmonc,
        'childHealthEpi': childHealthEpi,
        'nhisClaimsSubmission': nhisClaimsSubmission,
      };

  factory FacilityCapabilitySettings.fromJson(Map<String, dynamic> json) {
    return FacilityCapabilitySettings(
      opdConsultation: json['opdConsultation'] as bool? ?? true,
      diagnosticsLab: json['diagnosticsLab'] as bool? ?? true,
      pharmacyDispensing: json['pharmacyDispensing'] as bool? ?? true,
      maternalHealthAncPnc: json['maternalHealthAncPnc'] as bool? ?? true,
      deliveryEmonc: json['deliveryEmonc'] as bool? ?? false,
      childHealthEpi: json['childHealthEpi'] as bool? ?? true,
      nhisClaimsSubmission: json['nhisClaimsSubmission'] as bool? ?? true,
    );
  }
}

/// Evaluation assessment of production live-readiness.
class LiveReadinessAssessment {
  final bool isLivePermitted;
  final OperationalEnvironment activeEnvironment;
  final List<GovernanceDependencyRequirement> outstandingRequirements;
  final String statusSummary;

  const LiveReadinessAssessment({
    required this.isLivePermitted,
    required this.activeEnvironment,
    this.outstandingRequirements = const [],
    required this.statusSummary,
  });

  bool get hasOutstandingRequirements => outstandingRequirements.isNotEmpty;
}

/// Production Safety Gate: separates development/synthetic testing from live operation
/// without blocking software implementation of requested features.
class ProductionSafetyGate {
  final OperationalEnvironment environment;
  final List<GovernanceDependencyRequirement> _dependencies;

  const ProductionSafetyGate({
    this.environment = OperationalEnvironment.syntheticEvaluation,
    List<GovernanceDependencyRequirement> dependencies =
        defaultStandardDependencies,
  }) : _dependencies = dependencies;

  bool get isEvaluation =>
      environment == OperationalEnvironment.syntheticEvaluation;
  bool get isProduction =>
      environment == OperationalEnvironment.approvedClinicalOperation;

  static const List<GovernanceDependencyRequirement>
  defaultStandardDependencies = [
    GovernanceDependencyRequirement(
      id: 'hefra_facility_license',
      title: 'HeFRA Facility Inspection & Operational License',
      governingBody: 'Health Facilities Regulatory Agency (HeFRA)',
      evidenceRequired:
          'Signed HeFRA Facility Inspection Certificate and approved level accreditation.',
    ),
    GovernanceDependencyRequirement(
      id: 'device_storage_encryption',
      title: 'Local Device Storage Encryption & PIN Binding (Tablets & Laptops)',
      governingBody: 'HealthOS Device Security Profile',
      evidenceRequired:
          'AES-256 local encrypted storage with PBKDF2 facility key derivation on field tablet/laptop.',
      status: GovernanceApprovalStatus.verifiedApproved,
    ),
    GovernanceDependencyRequirement(
      id: 'dpc_data_controller_registration',
      title: 'Data Protection Commission (DPC) Registration',
      governingBody: 'Data Protection Commission Ghana (Act 843)',
      evidenceRequired:
          'Active Data Controller Registration Certificate under Act 843.',
    ),
    GovernanceDependencyRequirement(
      id: 'nhia_claims_accreditation',
      title: 'NHIA Claims Submission Accreditation',
      governingBody: 'National Health Insurance Authority (NHIA)',
      evidenceRequired:
          'Valid NHIA Provider Agreement and Claim-IT facility code.',
    ),
    GovernanceDependencyRequirement(
      id: 'district_d1_mpi_deployment',
      title: 'HealthOS District D1 MPI Directory & Cross-Facility Exchange',
      governingBody: 'HealthOS District Health Information Exchange',
      evidenceRequired:
          'Cloudflare D1 District MPI schema deployment, district facility binding, and patient crosswalk.',
      status: GovernanceApprovalStatus.verifiedApproved,
    ),
  ];

  List<GovernanceDependencyRequirement> get dependencies =>
      List.unmodifiable(_dependencies);

  /// Evaluates readiness. In [OperationalEnvironment.syntheticEvaluation], all
  /// workflows, tests, and clinical forms proceed unblocked.
  LiveReadinessAssessment evaluateReadiness() {
    if (environment == OperationalEnvironment.syntheticEvaluation) {
      return const LiveReadinessAssessment(
        isLivePermitted: false,
        activeEnvironment: OperationalEnvironment.syntheticEvaluation,
        statusSummary:
            'SYNTHETIC EVALUATION MODE: All clinical workflows, forms, diagnostics, '
            'and calculations are enabled for development and testing using fictional patients. '
            'Live clinical data entry is gated until facility accreditation.',
      );
    }

    final unmet = _dependencies.where((d) => !d.isApproved).toList();
    if (unmet.isEmpty) {
      return const LiveReadinessAssessment(
        isLivePermitted: true,
        activeEnvironment: OperationalEnvironment.approvedClinicalOperation,
        statusSummary: 'APPROVED CLINICAL OPERATION: All regulatory and encryption prerequisites verified.',
      );
    }

    return LiveReadinessAssessment(
      isLivePermitted: false,
      activeEnvironment: OperationalEnvironment.approvedClinicalOperation,
      outstandingRequirements: unmet,
      statusSummary:
          'LIVE OPERATION BLOCKED: ${unmet.length} external governance prerequisites remain pending. '
          'Continue development and synthetic testing in Synthetic Evaluation mode.',
    );
  }
}
