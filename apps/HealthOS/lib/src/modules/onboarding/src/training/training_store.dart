import 'dart:convert';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/training_dataset.dart';
import '../services/onboarding_service.dart';

/// An isolated snapshot of canonical records, never a production repository.
class TrainingDataset {
  TrainingDataset(
      {required this.facilityId,
      required this.version,
      required List<PatientRecord> patients,
      required List<EncounterRecord> encounters,
      this.unsupported = const {}})
      : patients = List.unmodifiable(patients),
        encounters = List.unmodifiable(encounters);
  final String facilityId;
  final String version;
  final List<PatientRecord> patients;
  final List<EncounterRecord> encounters;
  final Map<String, String> unsupported;
  String get idPrefix =>
      'training:${Uri.encodeComponent(facilityId)}:$version:';
  Map<String, int> get coverage {
    final counts = <String, int>{
      'Patients': patients.length,
      'Total encounters': encounters.length,
      'OPD encounters': 0,
      'ANC encounters': 0,
      'Family Planning encounters': 0,
      'Child Health & Immunisation': 0,
      'Referrals': 0,
      'Screening (TB/HTC)': 0,
      'Appointments': 0,
    };
    for (final e in encounters) {
      final type = e.clinicalData['serviceType'] as String? ?? 'OPD';
      switch (type) {
        case 'ANC':
          counts['ANC encounters'] = (counts['ANC encounters'] ?? 0) + 1;
        case 'FP':
          counts['Family Planning encounters'] = (counts['Family Planning encounters'] ?? 0) + 1;
        case 'CWC':
        case 'IMMUNISATION':
          counts['Child Health & Immunisation'] = (counts['Child Health & Immunisation'] ?? 0) + 1;
        case 'REFERRAL':
          counts['Referrals'] = (counts['Referrals'] ?? 0) + 1;
        case 'TB_SCREENING':
        case 'HTC':
        case 'SCREENING':
          counts['Screening (TB/HTC)'] = (counts['Screening (TB/HTC)'] ?? 0) + 1;
        case 'APPOINTMENT':
          counts['Appointments'] = (counts['Appointments'] ?? 0) + 1;
        default:
          counts['OPD encounters'] = (counts['OPD encounters'] ?? 0) + 1;
      }
    }
    return counts;
  }
  TrainingDatasetStatus get status => TrainingDatasetStatus(
      version: version,
      isLoaded: true,
      patientCount: patients.length,
      coverage: coverage);

  void validate() {
    final ids = patients.map((p) => p.id).toSet();
    if (ids.length != patients.length ||
        encounters.map((e) => e.id).toSet().length != encounters.length) {
      throw StateError('Duplicate training identifiers');
    }
    for (final p in patients) {
      if (!p.id.startsWith(idPrefix) ||
          p.facilityId != facilityId ||
          p.sourceSystem != 'healthos-training') {
        throw StateError(
            'Only explicitly marked training patients are allowed');
      }
    }
    for (final e in encounters) {
      if (!e.id.startsWith(idPrefix) ||
          e.facilityId != facilityId ||
          !ids.contains(e.patientId)) {
        throw StateError('Invalid training encounter relationship');
      }
    }
  }

  Map<String, Object?> toJson() => {
        'schema': 1,
        'trainingOnly': true,
        'facilityId': facilityId,
        'version': version,
        'patients': patients.map((p) => p.toJson()).toList(),
        'encounters': encounters.map((e) => e.toJson()).toList(),
        'unsupported': unsupported
      };
  factory TrainingDataset.fromJson(Map<String, dynamic> json) {
    if (json['schema'] != 1 || json['trainingOnly'] != true)
      throw StateError('Invalid training partition');
    final data = TrainingDataset(
        facilityId: json['facilityId'] as String,
        version: json['version'] as String,
        patients: (json['patients'] as List)
            .map((p) =>
                PatientRecord.fromJson(Map<String, dynamic>.from(p as Map)))
            .toList(),
        encounters: (json['encounters'] as List)
            .map((e) =>
                EncounterRecord.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        unsupported:
            Map<String, String>.from(json['unsupported'] as Map? ?? {}));
    data.validate();
    return data;
  }
}

/// Uses a dedicated key; has no production store, export, sync or claims client.
/// Every operation rechecks the current authenticated staff and facility context.
class TrainingStore {
  TrainingStore(
      {required this.session,
      required this.preferences,
      required this.facilityId,
      this.version = '2026.10'});
  final OnboardingService session;
  final SharedPreferences preferences;
  final String facilityId;
  final String version;
  String get storageKey =>
      'healthos.training.v1/${Uri.encodeComponent(facilityId)}/${Uri.encodeComponent(version)}';

  void requireAdmin() {
    final worker = session.activeWorker;
    final registered =
        session.staff.where((s) => s.id == worker?.id).firstOrNull;
    if (!session.isOnboarded ||
        session.facility?.id != facilityId ||
        worker == null ||
        registered == null ||
        !registered.isActive ||
        !registered.hasPermission('facility.admin')) {
      throw StateError(
          'Training requires an authenticated facility administrator');
    }
  }

  TrainingDataset preview(TrainingDataset dataset) {
    requireAdmin();
    _validateScope(dataset);
    return dataset;
  }

  void _validateScope(TrainingDataset dataset) {
    dataset.validate();
    if (dataset.facilityId != facilityId || dataset.version != version)
      throw StateError('Wrong training partition');
  }

  TrainingDataset? read() {
    requireAdmin();
    final raw = preferences.getString(storageKey);
    if (raw == null) return null;
    final data =
        TrainingDataset.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _validateScope(data);
    return data;
  }

  Future<TrainingDataset> load(TrainingDataset dataset,
      {required bool confirmed}) async {
    requireAdmin();
    if (!confirmed) throw StateError('Administrator confirmation required');
    _validateScope(dataset);
    final existing = read();
    if (existing != null) return existing;
    if (!await preferences.setString(storageKey, jsonEncode(dataset.toJson())))
      throw StateError('Training save failed');
    return dataset;
  }

  Future<void> reset({required bool confirmed}) async {
    requireAdmin();
    if (!confirmed) throw StateError('Administrator confirmation required');
    if (!await preferences.remove(storageKey))
      throw StateError('Training reset failed');
  }

  Never submitToProduction() => throw UnsupportedError(
      'Training records cannot be submitted, exported or synchronised to production');
}
