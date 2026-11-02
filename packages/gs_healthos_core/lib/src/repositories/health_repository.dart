import '../models/encounter.dart';
import '../models/patient.dart';
import '../models/referral.dart';

/// UI uses this interface. Backend, encrypted local store, and test fixtures
/// can implement it without changing Health Centre screens.
abstract interface class HealthRepository {
  Future<List<PatientRecord>> getPatients(String facilityId);
  Future<PatientRecord> addPatient(PatientRecord patient);
  Future<List<EncounterRecord>> getEncounters(String facilityId, String patientId);
  Future<EncounterRecord> addEncounter(EncounterRecord encounter);
  Future<List<ReferralRecord>> getInboundReferrals(String facilityId);
  Future<ReferralRecord> changeReferralStatus(String referralId, ReferralStatus next);
}
