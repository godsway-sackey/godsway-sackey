import 'dart:convert';

/// Evaluation-only care event. Facility and clinical permissions must be
/// enforced by the final authenticated repository before real use.
class RchRecord {
  const RchRecord({
    required this.id,
    required this.facilityId,
    required this.workerId,
    required this.kind,
    required this.patientId,
    required this.occurredOn,
    required this.recordedAt,
    required this.values,
    this.parentId,
    this.sourceFormId,
  });

  final String id;
  final String facilityId;
  final String workerId;
  final String kind;
  final String patientId;
  final String? parentId;
  final String occurredOn;
  final String recordedAt;
  final String? sourceFormId;
  final Map<String, dynamic> values;

  Map<String, dynamic> toJson() => {
        'id': id,
        'facilityId': facilityId,
        'workerId': workerId,
        'kind': kind,
        'patientId': patientId,
        'parentId': parentId,
        'occurredOn': occurredOn,
        'recordedAt': recordedAt,
        'sourceFormId': sourceFormId,
        'values': values,
      };

  factory RchRecord.fromJson(Map<String, dynamic> json) => RchRecord(
        id: json['id'] as String,
        facilityId: json['facilityId'] as String,
        workerId: json['workerId'] as String,
        kind: json['kind'] as String,
        patientId: json['patientId'] as String,
        parentId: json['parentId'] as String?,
        occurredOn: json['occurredOn'] as String,
        recordedAt: json['recordedAt'] as String,
        sourceFormId: json['sourceFormId'] as String?,
        values: Map<String, dynamic>.from(json['values'] as Map),
      );
}

abstract class RchRecordRepository {
  Future<List<RchRecord>> list({required String facilityId});
  Future<void> append(RchRecord record);
}

/// Exerciseable fake for domain/unit tests; not durable storage.
class MemoryRchRecordRepository implements RchRecordRepository {
  final List<RchRecord> _events = [];
  @override
  Future<void> append(RchRecord record) async {
    if (_events.any((e) => e.id == record.id)) {
      throw StateError('Duplicate RCH record ID');
    }
    RchRecordValidator.validateLink(record, _events);
    _events.add(record);
  }

  @override
  Future<List<RchRecord>> list({required String facilityId}) async =>
      List.unmodifiable(_events.where((e) => e.facilityId == facilityId));
}

/// Explicit cross-event validation. Form source validators run in the capture
/// screen as well. This protects the longitudinal maternal workflow at the
/// repository boundary, including when a UI changes or events are imported.
class RchRecordValidator {
  static void validateLink(RchRecord record, List<RchRecord> existing) {
    if (record.patientId.trim().isEmpty) {
      throw const FormatException('Patient identity required');
    }
    if (record.facilityId.trim().isEmpty || record.workerId.trim().isEmpty) {
      throw const FormatException('Facility and worker attribution required');
    }
    _validateDate(record.occurredOn, 'Event date');

    const linked = {
      'anc_visit': 'anc_registration',
      'fp_contact': 'fp_registration'
    };
    final parentKind = linked[record.kind];
    if (parentKind != null &&
        !existing.any((e) =>
            e.id == record.parentId &&
            e.kind == parentKind &&
            e.patientId == record.patientId &&
            e.facilityId == record.facilityId)) {
      throw FormatException(
          '${record.kind} must link to an existing $parentKind');
    }
    if (record.kind == 'anc_visit') {
      final visit = record.values['visitNo'];
      if (visit is! int || visit < 2) {
        throw const FormatException(
            'ANC subsequent visit number must be 2 or greater');
      }
      if (existing.any((e) =>
          e.parentId == record.parentId &&
          e.kind == 'anc_visit' &&
          e.values['visitNo'] == visit)) {
        throw const FormatException(
            'ANC visit number already recorded for this pregnancy');
      }
    }
    if (record.kind == 'fp_contact') {
      final classification = record.values['status'];
      const allowed = {
        'newAcceptor',
        'continuingAcceptor',
        'visit',
        'counsellingOnly'
      };
      if (!allowed.contains(classification)) {
        throw const FormatException(
            'Choose exactly one FP contact classification');
      }
    }

    switch (record.kind) {
      case 'maternal_delivery_event':
        _validateDelivery(record, existing);
      case 'maternal_pnc_visit':
        _validatePnc(record, existing);
      case 'newborn_followup_event':
        _validateNewbornFollowup(record, existing);
    }
  }

  static void _validateDelivery(RchRecord record, List<RchRecord> existing) {
    final pregnancy = _requirePregnancy(record, existing);
    if (record.occurredOn.compareTo(pregnancy.occurredOn) < 0) {
      throw const FormatException(
          'Delivery date cannot precede ANC registration');
    }
    final newborns = record.values['newborns'];
    if (newborns is! List || newborns.isEmpty) {
      throw const FormatException(
          'Delivery must record at least one newborn outcome');
    }
    final birthEventIds = <String>{};
    for (final newborn in newborns) {
      if (newborn is! Map) {
        throw const FormatException(
            'Each delivery newborn outcome must be structured');
      }
      final birthEventId = newborn['birthEventId'];
      if (birthEventId is! String ||
          birthEventId.trim().isEmpty ||
          !birthEventIds.add(birthEventId)) {
        throw const FormatException(
            'Each newborn outcome needs a unique birth event ID');
      }
    }
    if (record.values['status'] != 'voided' &&
        existing.any((e) =>
            e.kind == 'maternal_delivery_event' &&
            e.parentId == record.parentId &&
            e.patientId == record.patientId &&
            e.values['status'] != 'voided')) {
      throw const FormatException(
          'A completed delivery episode already exists for this pregnancy');
    }
  }

  static void _validatePnc(RchRecord record, List<RchRecord> existing) {
    final pregnancy = _requirePregnancy(record, existing);
    final visitNumber = record.values['visitNumber'];
    if (visitNumber is! int || visitNumber < 1) {
      throw const FormatException(
          'PNC visit number must be a positive integer');
    }
    final delivery = existing
        .where((e) =>
            e.kind == 'maternal_delivery_event' &&
            e.parentId == record.parentId &&
            e.patientId == record.patientId &&
            e.facilityId == record.facilityId &&
            e.values['status'] != 'voided')
        .firstOrNull;
    if (delivery == null) {
      throw const FormatException(
        'PNC must link to a recorded delivery episode, including an external or BBA delivery when applicable',
      );
    }
    if (record.occurredOn.compareTo(delivery.occurredOn) < 0 ||
        record.occurredOn.compareTo(pregnancy.occurredOn) < 0) {
      throw const FormatException(
          'PNC date cannot precede the linked delivery');
    }
    final deliveryEventId = record.values['deliveryEventId'];
    if (deliveryEventId != null && deliveryEventId != delivery.id) {
      throw const FormatException(
          'PNC delivery event must match the linked pregnancy delivery');
    }
    final deliveryDate = record.values['deliveryDate'];
    if (deliveryDate != null && deliveryDate != delivery.occurredOn) {
      throw const FormatException(
          'PNC delivery date must match the linked delivery record');
    }
    final postpartumDays = record.values['postpartumDaysAtVisit'];
    if (postpartumDays is! int || postpartumDays < 0) {
      throw const FormatException(
          'PNC postpartum days must be a non-negative integer');
    }
    final actualDays = _dateOnly(record.occurredOn)
        .difference(_dateOnly(delivery.occurredOn))
        .inDays;
    if (postpartumDays != actualDays) {
      throw const FormatException(
          'PNC postpartum days must match the linked delivery date');
    }
    final visits = existing
        .where((e) =>
            e.kind == 'maternal_pnc_visit' &&
            e.parentId == record.parentId &&
            e.patientId == record.patientId &&
            e.facilityId == record.facilityId &&
            e.values['status'] != 'voided')
        .toList();
    if (visits.any((e) => e.values['visitNumber'] == visitNumber)) {
      throw const FormatException(
          'PNC visit number already recorded for this pregnancy');
    }
    final expectedVisit = visits.length + 1;
    if (visitNumber != expectedVisit) {
      throw FormatException(
          'Record PNC visit $expectedVisit before visit $visitNumber');
    }
  }

  static void _validateNewbornFollowup(
      RchRecord record, List<RchRecord> existing) {
    final motherPatientId = record.values['motherPatientId'];
    if (motherPatientId is! String ||
        motherPatientId.trim().isEmpty ||
        motherPatientId == record.patientId) {
      throw const FormatException(
          'Newborn follow-up requires a distinct linked mother and newborn patient');
    }
    _requirePregnancy(record, existing, patientId: motherPatientId);
    final delivery = existing
        .where((e) =>
            e.kind == 'maternal_delivery_event' &&
            e.parentId == record.parentId &&
            e.patientId == motherPatientId &&
            e.facilityId == record.facilityId &&
            e.values['status'] != 'voided')
        .firstOrNull;
    if (delivery == null) {
      throw const FormatException(
          'Newborn follow-up must link to a recorded maternal delivery');
    }
    if (record.occurredOn.compareTo(delivery.occurredOn) < 0) {
      throw const FormatException(
          'Newborn follow-up date cannot precede delivery');
    }
    final birthEventId = record.values['birthEventId'];
    if (birthEventId is String && birthEventId.isNotEmpty) {
      final outcomes = delivery.values['newborns'] as List? ?? const [];
      if (!outcomes.any((outcome) =>
          outcome is Map && outcome['birthEventId'] == birthEventId)) {
        throw const FormatException(
            'Newborn follow-up birth event is not part of the linked delivery');
      }
    }
  }

  static RchRecord _requirePregnancy(
    RchRecord record,
    List<RchRecord> existing, {
    String? patientId,
  }) {
    if (record.parentId == null || record.parentId!.trim().isEmpty) {
      throw const FormatException('A stable pregnancy ID is required');
    }
    final pregnancy = existing
        .where((e) =>
            e.kind == 'anc_registration' &&
            e.parentId == record.parentId &&
            e.patientId == (patientId ?? record.patientId) &&
            e.facilityId == record.facilityId)
        .firstOrNull;
    if (pregnancy == null) {
      throw const FormatException(
          'Maternal event must link to an existing ANC pregnancy at this facility');
    }
    return pregnancy;
  }

  static void _validateDate(String value, String label) {
    if (DateTime.tryParse(value) == null) {
      throw FormatException('$label must be an ISO-8601 date');
    }
  }

  static DateTime _dateOnly(String value) {
    final date = DateTime.parse(value);
    return DateTime.utc(date.year, date.month, date.day);
  }
}

String encodeRchRecords(List<RchRecord> events) =>
    jsonEncode(events.map((e) => e.toJson()).toList());

List<RchRecord> decodeRchRecords(String json) => (jsonDecode(json) as List)
    .map((e) => RchRecord.fromJson(Map<String, dynamic>.from(e as Map)))
    .toList();
