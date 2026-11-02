import 'package:gs_mpi/gs_mpi.dart';

enum HealthRecordType {
  clinicalEncounter('clinical_encounter', 'Clinical Visits'),
  diagnosis('diagnosis', 'Diagnoses & Medical History'),
  prescription('prescription', 'Prescriptions & Medicines'),
  labResult('lab_result', 'Laboratory Results'),
  immunisation('immunisation', 'Immunisations'),
  maternalCare('maternal_care', 'Maternal & Child Health'),
  referral('referral', 'Referrals'),
  document('document', 'Medical Documents'),
  screening('screening', 'Screening Events'),
  diary('diary', 'Health Tracker Entries'),
  other('other', 'Other Records');

  final String code;
  final String label;
  const HealthRecordType(this.code, this.label);
}

/// A patient-facing longitudinal health record item.
class HealthRecord {
  final EntityId id;
  final HealthRecordType type;
  final String title;
  final String summary;
  final DateTime date;
  final bool isPatientEntered;
  final String? subjectId; // null or 'SELF' for account owner, or dependantId for family member
  final ProvenanceMetadata provenance;
  final Map<String, dynamic> details;

  const HealthRecord({
    required this.id,
    required this.type,
    required this.title,
    required this.summary,
    required this.date,
    this.isPatientEntered = false,
    this.subjectId,
    required this.provenance,
    this.details = const {},
  });

  Map<String, dynamic> toJson() => {
    'id': id.value,
    'type': type.code,
    'title': title,
    'summary': summary,
    'date': date.toUtc().toIso8601String(),
    'isPatientEntered': isPatientEntered,
    if (subjectId != null) 'subjectId': subjectId,
    'provenance': provenance.toJson(),
    'details': details,
  };

  factory HealthRecord.fromJson(Map<String, dynamic> json) {
    return HealthRecord(
      id: EntityId(json['id'] as String),
      type: HealthRecordType.values.firstWhere(
        (t) => t.code == json['type'],
        orElse: () => HealthRecordType.clinicalEncounter,
      ),
      title: json['title'] as String,
      summary: json['summary'] as String,
      date: DateTime.parse(json['date'] as String).toUtc(),
      isPatientEntered: json['isPatientEntered'] as bool? ?? false,
      subjectId: json['subjectId'] as String?,
      provenance: ProvenanceMetadata.fromJson(
        Map<String, dynamic>.from(json['provenance'] as Map),
      ),
      details: Map<String, dynamic>.from(json['details'] as Map? ?? {}),
    );
  }
}
