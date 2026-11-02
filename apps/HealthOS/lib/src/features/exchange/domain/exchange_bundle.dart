import 'dart:convert';
import 'package:meta/meta.dart';
import '../../patients/domain/patient.dart';
import '../../opd/domain/encounter.dart';
import '../../../core/domain/facility.dart';
import '../../../core/domain/worker.dart';
import '../../../core/domain/audit_event.dart';

@immutable
class ClinicOSExchangeBundle {
  final String schema;
  final String version;
  final DateTime exportedAt;
  final Map<String, dynamic> source;
  final List<Map<String, dynamic>> patients;
  final List<Map<String, dynamic>> encounters;
  final List<Map<String, dynamic>> vitals;
  final List<Map<String, dynamic>> referrals;
  final List<Map<String, dynamic>> audit;

  const ClinicOSExchangeBundle({
    this.schema = 'urn:healthos:chps:exchange:v1',
    this.version = '1.0.0',
    required this.exportedAt,
    required this.source,
    required this.patients,
    required this.encounters,
    required this.vitals,
    required this.referrals,
    required this.audit,
  });

  static ClinicOSExchangeBundle create({
    required Facility facility,
    required Worker worker,
    required List<Patient> patientList,
    required List<Encounter> encounterList,
    required List<AuditEvent> auditList,
    Set<String>? enabledModules,
  }) {
    final includePatients =
        enabledModules == null || enabledModules.contains('patients');
    final includeOpd = enabledModules == null || enabledModules.contains('opd');
    final includeVitals =
        enabledModules == null || enabledModules.contains('vitals');
    final includeReferrals =
        enabledModules == null || enabledModules.contains('referrals');
    final includeAudit =
        enabledModules == null || enabledModules.contains('audit');

    final expPatients = !includePatients
        ? <Map<String, dynamic>>[]
        : patientList.map((p) => {
          'id': p.id,
          'patientId': p.folderNumber,
          'fullName': p.fullName,
          'dob': p.dateOfBirth,
          'dateOfBirth': p.dateOfBirth,
          'sex': p.sex,
          'maritalStatus': p.maritalStatus,
          'education': p.education,
          if (p.educationCode != null) 'educationCode': p.educationCode,
          if (p.educationStatus != null) 'educationStatus': p.educationStatus,
          if (p.educationSpecified != null)
            'educationSpecified': p.educationSpecified,
          'occupation': p.occupation,
          if (p.occupationCode != null) 'occupationCode': p.occupationCode,
          if (p.occupationSpecified != null)
            'occupationSpecified': p.occupationSpecified,
          if (p.phone != null) 'phone': p.phone,
          if (p.community != null) 'community': p.community,
          'sponsorType': p.sponsorType,
          if (p.nhisNumber != null) 'nhisNumber': p.nhisNumber,
          if (p.nhisNumber != null) 'insuranceNo': p.nhisNumber,
          'isExternalFacilityPatient': p.isExternalFacilityPatient,
          if (p.externalFacilityId != null)
            'externalFacilityId': p.externalFacilityId,
          if (p.externalFacilityName != null)
            'externalFacilityName': p.externalFacilityName,
          if (p.bloodGroup != null) 'bloodGroup': p.bloodGroup,
          if (p.allergies != null) 'allergies': p.allergies,
          'createdAt': p.createdAt.toIso8601String(),
          'createdBy': p.createdBy,
        }).toList();

    final expEncounters = !includeOpd
        ? <Map<String, dynamic>>[]
        : encounterList.map((e) => {
          'id': e.id,
          'patientId': e.patientId,
          'visitDate': e.startedAt.toIso8601String(),
          'opdStartAt': e.startedAt.toIso8601String(),
          'closedAt': e.completedAt.toIso8601String(),
          'dischargedAt': e.completedAt.toIso8601String(),
          'type': 'OUTPATIENT',
          'status': e.outcome == 'REFERRED' ? 'REFERRED' : 'DISCHARGED',
          'attendanceStatus':
              e.outcome == 'REFERRED' ? 'REFERRED' : 'DISCHARGED',
          'assignedTo': e.workerId,
          'dischargedBy': e.workerId,
          'caseClassification': e.caseClassification,
          if (e.nhisCcc != null) 'nhisCcc': e.nhisCcc,
          'complaint': e.chiefComplaint,
          'notes': [e.assessment, e.clinicalNotes]
              .where((s) => s != null && s.isNotEmpty)
              .join(' | '),
          'diagnosis': e.diagnosis,
          'provisionalDiagnosis': e.icd10Code ?? e.diagnosis,
          'plan': e.treatment,
        }).toList();

    final expVitals = !includeVitals
        ? <Map<String, dynamic>>[]
        : encounterList
        .where((e) => e.observations.hasAny)
        .map((e) => {
              'id': 'vit-${e.id}',
              'patientId': e.patientId,
              'encounterId': e.id,
              'recordedAt': e.startedAt.toIso8601String(),
              'recordedBy': e.workerId,
              if (e.observations.temperatureC != null)
                'temp': e.observations.temperatureC,
              if (e.observations.systolic != null)
                'bp_sys': e.observations.systolic,
              if (e.observations.diastolic != null)
                'bp_dia': e.observations.diastolic,
              if (e.observations.pulseBpm != null)
                'hr': e.observations.pulseBpm,
              if (e.observations.respiratoryRate != null)
                'rr': e.observations.respiratoryRate,
              if (e.observations.weightKg != null)
                'weight': e.observations.weightKg,
              if (e.observations.heightCm != null)
                'heightCm': e.observations.heightCm,
              if (e.observations.spo2 != null) 'spo2': e.observations.spo2,
              if (e.observations.bloodGlucose != null)
                'bloodGlucose': e.observations.bloodGlucose,
            })
        .toList();

    final expReferrals = !includeReferrals
        ? <Map<String, dynamic>>[]
        : encounterList
        .where((e) => e.outcome == 'REFERRED')
        .map((e) => {
              'id': 'ref-${e.id}',
              'patientId': e.patientId,
              'referralDate': e.completedAt.toIso8601String(),
              'priority': e.referralPriority ?? 'Urgent',
              'status': 'OPEN',
              'referredTo': e.referralDestination ?? 'District Hospital',
              'reason': e.referralReason ??
                  'Referred for higher-level clinical management',
              'transportRequired': e.transportRequired ?? 'NO',
              'createdAt': e.completedAt.toIso8601String(),
            })
        .toList();

    final expAudit = !includeAudit
        ? <Map<String, dynamic>>[]
        : auditList.map((a) => a.toJson()).toList();

    return ClinicOSExchangeBundle(
      exportedAt: DateTime.now(),
      source: {
        'facilityId': facility.id,
        'facilityName': facility.name,
        'facilityType': facility.facilityType,
        'district': facility.district,
        'community': facility.community,
        'workerId': worker.id,
        'workerName': worker.displayName,
      },
      patients: expPatients,
      encounters: expEncounters,
      vitals: expVitals,
      referrals: expReferrals,
      audit: expAudit,
    );
  }

  String toJsonString({bool pretty = true}) {
    final data = {
      r'$schema': schema,
      'version': version,
      'exportedAt': exportedAt.toIso8601String(),
      'source': source,
      'patients': patients,
      'encounters': encounters,
      'vitals': vitals,
      'referrals': referrals,
      'audit': audit,
    };
    if (pretty) {
      return const JsonEncoder.withIndent('  ').convert(data);
    }
    return jsonEncode(data);
  }

  factory ClinicOSExchangeBundle.fromJson(Map<String, dynamic> json) {
    return ClinicOSExchangeBundle(
      schema: json[r'$schema'] as String? ?? 'urn:healthos:chps:exchange:v1',
      version: json['version'] as String? ?? '1.0.0',
      exportedAt: DateTime.tryParse(json['exportedAt'] as String? ?? '') ??
          DateTime.now(),
      source: Map<String, dynamic>.from(json['source'] as Map? ?? {}),
      patients: (json['patients'] as List<dynamic>? ?? [])
          .map((p) => Map<String, dynamic>.from(p as Map))
          .toList(),
      encounters: (json['encounters'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      vitals: (json['vitals'] as List<dynamic>? ?? [])
          .map((v) => Map<String, dynamic>.from(v as Map))
          .toList(),
      referrals: (json['referrals'] as List<dynamic>? ?? [])
          .map((r) => Map<String, dynamic>.from(r as Map))
          .toList(),
      audit: (json['audit'] as List<dynamic>? ?? [])
          .map((a) => Map<String, dynamic>.from(a as Map))
          .toList(),
    );
  }
}
