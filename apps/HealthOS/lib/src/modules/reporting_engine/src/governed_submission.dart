import 'package:health_centre_app/gs_domain_common.dart';

enum GovernedSubmissionStatus {
  received('received'),
  validationFailed('validation_failed'),
  pendingReview('pending_review'),
  accepted('accepted'),
  superseded('superseded'),
  late('late'),
  missing('missing');

  const GovernedSubmissionStatus(this.code);
  final String code;
}

class AggregateReportingSubmission {
  const AggregateReportingSubmission({
    required this.submissionId,
    required this.schemaVersion,
    required this.organisationId,
    required this.networkId,
    required this.facilityId,
    required this.reportType,
    required this.facilityPackage,
    required this.periodStart,
    required this.periodEnd,
    required this.generatedAt,
    required this.sourceRevision,
    required this.domains,
    required this.provenance,
    required this.integrityChecksum,
  });

  final String submissionId;
  final String schemaVersion;
  final EntityId organisationId;
  final EntityId networkId;
  final EntityId facilityId;
  final String reportType;
  final String facilityPackage;
  final DateTime periodStart;
  final DateTime periodEnd;
  final DateTime generatedAt;
  final int sourceRevision;
  final Map<String, Map<String, num>> domains;
  final ProvenanceMetadata provenance;
  final String integrityChecksum;
}

class GovernedSubmissionRecord {
  const GovernedSubmissionRecord({
    required this.submission,
    required this.status,
    required this.receivedAt,
    this.validationErrors = const [],
  });

  final AggregateReportingSubmission submission;
  final GovernedSubmissionStatus status;
  final DateTime receivedAt;
  final List<String> validationErrors;

  GovernedSubmissionRecord withStatus(GovernedSubmissionStatus value) =>
      GovernedSubmissionRecord(
        submission: submission,
        status: value,
        receivedAt: receivedAt,
        validationErrors: validationErrors,
      );
}

class SubmissionReceipt {
  const SubmissionReceipt({
    required this.record,
    required this.idempotentReplay,
  });
  final GovernedSubmissionRecord record;
  final bool idempotentReplay;
}
