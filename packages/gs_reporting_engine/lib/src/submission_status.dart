import 'reporting_package.dart';

enum SubmissionStatus {
  pendingReview('pending_review', 'Pending Review'),
  accepted('accepted', 'Accepted'),
  rejected('rejected', 'Rejected / Validation Failed');

  final String code;
  final String label;
  const SubmissionStatus(this.code, this.label);
}

/// Record of an evaluated facility reporting package submission.
class FacilitySubmission {
  final ReportingPackage package;
  final SubmissionStatus status;
  final List<String> validationErrors;
  final DateTime evaluatedAt;

  const FacilitySubmission({
    required this.package,
    required this.status,
    this.validationErrors = const [],
    required this.evaluatedAt,
  });

  bool get isAccepted => status == SubmissionStatus.accepted;
}
