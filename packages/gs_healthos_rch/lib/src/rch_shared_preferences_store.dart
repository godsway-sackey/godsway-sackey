import 'package:shared_preferences/shared_preferences.dart';
import 'rch_records.dart';

/// Synthetic evaluation convenience store. Unencrypted preferences are NEVER
/// an acceptable real-patient repository. Replace this adapter with the
/// authorised encrypted offline + HealthOS Cloud repository for field use.
class RchEvaluationPrefsRepository implements RchRecordRepository {
  RchEvaluationPrefsRepository({this.storageNamespace = 'healthos_rch_eval_v1'});

  final String storageNamespace;
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  String _key(String facilityId) => '$storageNamespace:$facilityId';

  @override
  Future<List<RchRecord>> list({required String facilityId}) async {
    final raw = await _prefs.getString(_key(facilityId));
    if (raw == null) return [];
    return decodeRchRecords(raw);
  }

  @override
  Future<void> append(RchRecord record) async {
    final existing = await list(facilityId: record.facilityId);
    if (existing.any((e) => e.id == record.id)) {
      throw StateError('Duplicate RCH event');
    }
    RchRecordValidator.validateLink(record, existing);
    final updated = [...existing, record];
    await _prefs.setString(_key(record.facilityId), encodeRchRecords(updated));
  }
}
