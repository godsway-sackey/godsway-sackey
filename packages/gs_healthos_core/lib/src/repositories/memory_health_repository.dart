import '../models/encounter.dart';
import '../models/patient.dart';
import '../models/referral.dart';
import 'health_repository.dart';

/// Synthetic DEMO ONLY: never stores real health data, does not persist on restart,
/// and does not implement production authentication or cross-facility permissions.
class MemoryHealthRepository implements HealthRepository {
  MemoryHealthRepository({List<PatientRecord> patients = const [],
    List<EncounterRecord> encounters = const [],
    List<ReferralRecord> referrals = const []})
      : _patients = List.of(patients),
        _encounters = List.of(encounters),
        _referrals = List.of(referrals);

  final List<PatientRecord> _patients;
  final List<EncounterRecord> _encounters;
  final List<ReferralRecord> _referrals;

  @override
  Future<List<PatientRecord>> getPatients(String facilityId) async =>
      List.unmodifiable(_patients.where((p) => p.facilityId == facilityId));

  @override
  Future<PatientRecord> addPatient(PatientRecord patient) async {
    if (_patients.any((p) => p.id == patient.id)) throw StateError('Duplicate patient ID');
    _patients.add(patient);
    return patient;
  }

  @override
  Future<List<EncounterRecord>> getEncounters(String facilityId, String patientId) async =>
      List.unmodifiable(_encounters.where((e) => e.facilityId == facilityId && e.patientId == patientId));

  @override
  Future<EncounterRecord> addEncounter(EncounterRecord encounter) async {
    if (_encounters.any((e) => e.id == encounter.id)) throw StateError('Duplicate encounter ID');
    if (!_patients.any((p) => p.id == encounter.patientId && p.facilityId == encounter.facilityId)) {
      throw StateError('Patient not available in this facility');
    }
    _encounters.add(encounter);
    return encounter;
  }

  @override
  Future<List<ReferralRecord>> getInboundReferrals(String facilityId) async =>
      List.unmodifiable(_referrals.where((r) => r.toFacilityId == facilityId));

  @override
  Future<ReferralRecord> changeReferralStatus(String referralId, ReferralStatus next) async {
    final index = _referrals.indexWhere((r) => r.id == referralId);
    if (index < 0) throw StateError('Referral not found');
    final updated = _referrals[index].transition(next);
    _referrals[index] = updated;
    return updated;
  }
}
