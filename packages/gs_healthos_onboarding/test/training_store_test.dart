import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:gs_healthos_core/gs_healthos_core.dart';
import 'package:gs_healthos_onboarding/gs_healthos_onboarding.dart';
import 'package:shared_preferences/shared_preferences.dart';

const trainingAdmin = StaffMember(
    id: 'admin',
    name: 'Test Admin',
    username: 'admin',
    pin: '123456',
    professionalRole: 'Administrator',
    permissions: {'facility.admin', 'facility.write'});
const trainingNurse = StaffMember(
    id: 'nurse',
    name: 'Test Nurse',
    username: 'nurse',
    pin: '123456',
    professionalRole: 'Nurse',
    permissions: {'patient.write'});
Future<OnboardingService> trainingSession(SharedPreferences prefs,
    {String facilityId = 'facility'}) async {
  final session = OnboardingService();
  await session.init(prefs: prefs);
  await session.completeOnboarding(OnboardingState(
      facility: OnboardingFacility(
          id: facilityId,
          name: 'Test Facility',
          identifier: facilityId,
          tier: FacilityTier.chpsCompound,
          region: '',
          district: '',
          subdistrict: '',
          communityOrTown: '',
          contactPhone: '',
          contactEmail: ''),
      initialAdmin: trainingAdmin,
      staffMembers: [trainingNurse]));
  return session;
}

TrainingDataset sampleTraining({String facilityId = 'facility'}) {
  final prefix = 'training:$facilityId:2026.10:';
  return TrainingDataset(facilityId: facilityId, version: '2026.10', patients: [
    PatientRecord(
        id: '${prefix}p1',
        facilityId: facilityId,
        givenName: 'Fictional',
        familyName: 'Person 1',
        sexCode: 'unknown',
        createdAt: DateTime.utc(2026, 1, 1),
        sourceSystem: 'healthos-training')
  ], encounters: [
    EncounterRecord(
        id: '${prefix}e1',
        facilityId: facilityId,
        patientId: '${prefix}p1',
        occurredAt: DateTime.utc(2026, 2, 1),
        recordedBy: '${prefix}instructor')
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  late OnboardingService session;
  late TrainingStore store;
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'production.patients': '[{"id":"real"}]',
      'production.stock': 'unchanged',
      'production.finance': 'unchanged'
    });
    prefs = await SharedPreferences.getInstance();
    session = await trainingSession(prefs);
    store = TrainingStore(
        session: session, preferences: prefs, facilityId: 'facility');
  });
  test(
      'preview writes nothing; load, restart, reload and reset preserve all other keys',
      () async {
    final before = {for (final key in prefs.getKeys()) key: prefs.get(key)};
    store.preview(sampleTraining());
    expect({for (final key in prefs.getKeys()) key: prefs.get(key)}, before);
    await store.load(sampleTraining(), confirmed: true);
    final raw = prefs.getString(store.storageKey);
    await store.load(sampleTraining(), confirmed: true);
    expect(prefs.getString(store.storageKey), raw);
    final restartedSession = OnboardingService();
    await restartedSession.init(prefs: prefs);
    final reopened = TrainingStore(
        session: restartedSession, preferences: prefs, facilityId: 'facility');
    expect(reopened.read()!.patients.single.id,
        sampleTraining().patients.single.id);
    expect(reopened.read()!.encounters.single.patientId,
        reopened.read()!.patients.single.id);
    await reopened.reset(confirmed: true);
    expect(reopened.read(), isNull);
    expect({for (final key in prefs.getKeys()) key: prefs.get(key)}, before);
  });
  test('logged out and non-admin cannot preview, read, load or reset',
      () async {
    for (final nurse in [true, false]) {
      if (nurse) {
        await session.authenticate('nurse', '123456');
      } else {
        await session.logout();
      }
      expect(() => store.preview(sampleTraining()), throwsStateError);
      expect(store.read, throwsStateError);
      await expectLater(
          store.load(sampleTraining(), confirmed: true), throwsStateError);
      await expectLater(store.reset(confirmed: true), throwsStateError);
    }
  });
  test(
      'requires confirmation, rejects cross-facility and production payloads and live submission',
      () async {
    await expectLater(
        store.load(sampleTraining(), confirmed: false), throwsStateError);
    await expectLater(store.reset(confirmed: false), throwsStateError);
    await expectLater(
        store.load(sampleTraining(facilityId: 'other'), confirmed: true),
        throwsStateError);
    final json = jsonDecode(jsonEncode(sampleTraining().toJson()))
        as Map<String, dynamic>;
    json['patients'][0]['id'] = 'production-id';
    expect(() => TrainingDataset.fromJson(json), throwsStateError);
    expect(store.submitToProduction, throwsUnsupportedError);
    final wrong = TrainingStore(
        session: session, preferences: prefs, facilityId: 'other');
    expect(wrong.read, throwsStateError);
  });
}
