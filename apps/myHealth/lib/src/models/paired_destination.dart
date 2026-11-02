import 'package:gs_mpi/gs_mpi.dart';
import 'myhealth_share.dart';

/// A facility, clinic, or specialist destination paired via QR code.
/// Saved locally for reuse so manual destination entry is removed.
class PairedDestination {
  final EntityId id;
  final String facilityName;
  final String? facilityId;
  final String? specialistName;
  final String? contactHint;
  final String pairingType; // 'facility', 'clinic', 'specialist'
  final DateTime pairedAt;
  final String? pairingToken;
  final bool isVerified;

  const PairedDestination({
    required this.id,
    required this.facilityName,
    this.facilityId,
    this.specialistName,
    this.contactHint,
    this.pairingType = 'clinic',
    required this.pairedAt,
    this.pairingToken,
    this.isVerified = true,
  });

  /// Converts to the standard [ShareDestination] used in share bundles.
  ShareDestination toShareDestination() {
    final effectiveContact = [
      if (specialistName != null && specialistName!.isNotEmpty) specialistName,
      if (contactHint != null && contactHint!.isNotEmpty) contactHint,
    ].join(' — ');

    return ShareDestination(
      facilityName: facilityName,
      facilityId: facilityId,
      contactHint: effectiveContact.isNotEmpty ? effectiveContact : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id.value,
    'facilityName': facilityName,
    if (facilityId != null && facilityId!.isNotEmpty) 'facilityId': facilityId,
    if (specialistName != null && specialistName!.isNotEmpty)
      'specialistName': specialistName,
    if (contactHint != null && contactHint!.isNotEmpty)
      'contactHint': contactHint,
    'pairingType': pairingType,
    'pairedAt': pairedAt.toUtc().toIso8601String(),
    if (pairingToken != null && pairingToken!.isNotEmpty)
      'pairingToken': pairingToken,
    'isVerified': isVerified,
  };

  factory PairedDestination.fromJson(Map<String, dynamic> json) {
    return PairedDestination(
      id: EntityId(json['id'] as String),
      facilityName: json['facilityName'] as String,
      facilityId: json['facilityId'] as String?,
      specialistName: json['specialistName'] as String?,
      contactHint: json['contactHint'] as String?,
      pairingType: json['pairingType'] as String? ?? 'clinic',
      pairedAt: DateTime.parse(json['pairedAt'] as String).toUtc(),
      pairingToken: json['pairingToken'] as String?,
      isVerified: json['isVerified'] as bool? ?? true,
    );
  }
}
