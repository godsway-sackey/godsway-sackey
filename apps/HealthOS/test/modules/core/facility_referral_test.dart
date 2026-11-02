import 'package:health_centre_app/gs_healthos_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('HeFRA and NHIA permissions are independent', () {
    const facility = FacilityProfile(
      id: 'hc-eval',
      name: 'Evaluation HC',
      tier: FacilityTier.healthCentre,
      careMode: CareMode.directCare,
      enabledServices: {
        ServiceCapability.delivery,
        ServiceCapability.nhisClaimPreparation
      },
    );
    expect(facility.canRecordFacilityDelivery, isTrue);
    expect(facility.canCreateNhisClaimDraft, isFalse);
  });

  test('referral transitions are constrained', () {
    final referral = ReferralRecord(
      id: 'r1',
      patientId: 'p1',
      fromFacilityId: 'chps-1',
      toFacilityId: 'hc-1',
      reason: 'Evaluation referral',
      createdAt: DateTime.utc(2026, 10, 9),
    );
    expect(referral.transition(ReferralStatus.acknowledged).status,
        ReferralStatus.acknowledged);
    expect(
        () => referral.transition(ReferralStatus.completed), throwsStateError);
  });
}
