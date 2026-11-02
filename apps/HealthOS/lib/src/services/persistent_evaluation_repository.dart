import 'dart:convert';
import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Synthetic evaluation persistence only. It must be replaced by the encrypted
/// local store and authenticated backend before any real patient data is used.
class PersistentEvaluationRepository implements HealthRepository {
  PersistentEvaluationRepository({this.namespace = 'health_centre_eval_v2'});
  final String namespace;
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  String _key(String facilityId, String resource) => '$namespace:$facilityId:$resource';
  Future<List<T>> _read<T>(String key, T Function(Map<String,dynamic>) decode) async {
    final raw = await _prefs.getString(key); if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => decode(Map<String,dynamic>.from(e as Map))).toList();
  }
  Future<void> _write(String key, List<Map<String,Object?>> values) => _prefs.setString(key,jsonEncode(values));
  @override Future<List<PatientRecord>> getPatients(String facilityId) => _read(_key(facilityId,'patients'),PatientRecord.fromJson);
  @override Future<PatientRecord> addPatient(PatientRecord patient) async { final all=await getPatients(patient.facilityId); if(all.any((p)=>p.id==patient.id)) throw StateError('Duplicate patient ID'); await _write(_key(patient.facilityId,'patients'),[...all.map((p)=>p.toJson()),patient.toJson()]); return patient; }
  @override Future<List<EncounterRecord>> getEncounters(String facilityId,String patientId) async => (await _read(_key(facilityId,'encounters'),EncounterRecord.fromJson)).where((e)=>e.patientId==patientId).toList();
  @override Future<EncounterRecord> addEncounter(EncounterRecord encounter) async { final patients=await getPatients(encounter.facilityId); if(!patients.any((p)=>p.id==encounter.patientId))throw StateError('Patient not available in this facility'); final all=await _read(_key(encounter.facilityId,'encounters'),EncounterRecord.fromJson); if(all.any((e)=>e.id==encounter.id))throw StateError('Duplicate encounter ID'); await _write(_key(encounter.facilityId,'encounters'),[...all.map((e)=>e.toJson()),encounter.toJson()]); return encounter; }
  @override Future<List<ReferralRecord>> getInboundReferrals(String facilityId) async => const [];
  @override Future<ReferralRecord> changeReferralStatus(String referralId,ReferralStatus next) async => throw UnsupportedError('Connect the authenticated referral API');
}
