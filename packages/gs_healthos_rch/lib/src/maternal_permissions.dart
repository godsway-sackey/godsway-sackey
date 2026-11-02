import 'maternal_models.dart';
import 'rch_records.dart';

/// Thrown when a maternal record is structurally invalid.
class MaternalAuthorizationException implements Exception {
  const MaternalAuthorizationException(this.message);
  final String message;

  @override
  String toString() => 'MaternalAuthorizationException: $message';
}

/// Service-level validation for delivery records. Facility and role capability
/// metadata is deliberately not an access gate during the current rollout.
class MaternalAuthorizationGuard {
  const MaternalAuthorizationGuard();

  static void validateDelivery(
    DeliveryRecord delivery,
    FacilityCapabilitySnapshot capability, {
    bool workerAuthorized = true,
  }) {
    if (delivery.newborns.isEmpty) {
      throw const FormatException(
          'Delivery must record at least one newborn outcome');
    }
  }

  /// Same validation for raw RchRecord
  static void validateDeliveryRecord(
    RchRecord record,
    FacilityCapabilitySnapshot capability, {
    bool workerAuthorized = true,
  }) {
    if (record.kind == 'maternal_delivery_event' || record.kind == 'delivery') {
      final newborns = record.values['newborns'];
      if (newborns is! List || newborns.isEmpty) {
        throw const FormatException(
            'Delivery must record at least one newborn outcome');
      }
    }
  }
}
