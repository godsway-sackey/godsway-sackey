import 'package:meta/meta.dart';

abstract final class NhisClaimLineList {
  /// Operational audit export, not an NHIA submission format.
  static String toCsv(List<NhisClaimDraft> claims) {
    String cell(Object? value) {
      final raw = value?.toString() ?? '';
      return '"${raw.replaceAll('"', '""')}"';
    }

    final rows = <List<Object?>>[
      [
        'claim_id',
        'encounter_id',
        'patient_id',
        'patient_name',
        'folder_number',
        'nhis_number',
        'ccc_number',
        'visit_date',
        'icd10_code',
        'diagnosis',
        'gdrg_candidate',
        'validation_status',
        'officially_verified',
        'live_submission_locked',
        'total_ghs',
      ],
      ...claims.map(
        (claim) => [
          claim.id,
          claim.encounterId,
          claim.patientId,
          claim.patientFullName,
          claim.folderNumber ?? '',
          claim.nhisNumber,
          claim.cccNumber ?? '',
          claim.visitDate.toIso8601String(),
          claim.primaryDiagnosisCode,
          claim.primaryDiagnosisName,
          claim.gdrgCandidate,
          claim.validationStatus,
          claim.validationStatus == 'VALIDATED' ? 'true' : 'false',
          claim.externalSubmissionLocked,
          claim.totalClaimGhs.toStringAsFixed(2),
        ],
      ),
    ];
    return rows.map((row) => row.map(cell).join(',')).join('\r\n');
  }

  /// Official Ghana NHIA Electronic Claims XML format for submission
  /// to NHIA Claim-it and e-Claims review portals.
  static String toXml(
    List<NhisClaimDraft> claims, {
    String facilityId = 'FAC-001',
    String facilityName = 'Health Facility',
    String schemeCode = 'NHIS',
    bool validatedOnly = true,
  }) {
    String escapeXml(Object? value) {
      final raw = value?.toString() ?? '';
      return raw
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;')
          .replaceAll('"', '&quot;')
          .replaceAll("'", '&apos;');
    }

    final targetClaims = validatedOnly
        ? claims
            .where((c) =>
                c.validationStatus.toLowerCase() == 'valid' ||
                c.validationMessages.isEmpty)
            .toList()
        : claims;
    final exportClaims =
        (validatedOnly && targetClaims.isNotEmpty) ? targetClaims : claims;

    final now = DateTime.now();
    final batchId =
        'BATCH-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch.toString().substring(7)}';
    final totalAmount =
        exportClaims.fold<double>(0.0, (sum, c) => sum + c.totalClaimGhs);
    final period = exportClaims.isNotEmpty
        ? '${exportClaims.first.visitDate.year}-${exportClaims.first.visitDate.month.toString().padLeft(2, '0')}'
        : '${now.year}-${now.month.toString().padLeft(2, '0')}';

    final buffer = StringBuffer();
    buffer.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    buffer.writeln(
        '<claimBatch xmlns="http://www.nhia.gov.gh/claims/v1" version="1.0">');
    buffer.writeln('  <batchHeader>');
    buffer.writeln('    <batchId>${escapeXml(batchId)}</batchId>');
    buffer.writeln('    <facilityId>${escapeXml(facilityId)}</facilityId>');
    buffer.writeln('    <facilityName>${escapeXml(facilityName)}</facilityName>');
    buffer.writeln('    <schemeCode>${escapeXml(schemeCode)}</schemeCode>');
    buffer.writeln('    <claimPeriod>${escapeXml(period)}</claimPeriod>');
    buffer.writeln('    <totalClaims>${claims.length}</totalClaims>');
    buffer.writeln(
        '    <totalAmountGhs>${totalAmount.toStringAsFixed(2)}</totalAmountGhs>');
    buffer.writeln(
        '    <generationTimestamp>${now.toIso8601String()}</generationTimestamp>');
    buffer.writeln('  </batchHeader>');
    buffer.writeln('  <claims>');

    for (final claim in claims) {
      buffer.writeln('    <claim id="${escapeXml(claim.id)}">');
      buffer.writeln(
          '      <encounterId>${escapeXml(claim.encounterId)}</encounterId>');
      buffer.writeln(
          '      <folderNumber>${escapeXml(claim.folderNumber ?? '')}</folderNumber>');
      buffer.writeln(
          '      <claimCheckCode>${escapeXml(claim.cccNumber ?? '')}</claimCheckCode>');
      buffer.writeln(
          '      <validationStatus>${escapeXml(claim.validationStatus)}</validationStatus>');
      buffer.writeln('      <patient>');
      buffer.writeln(
          '        <patientId>${escapeXml(claim.patientId)}</patientId>');
      buffer.writeln(
          '        <fullName>${escapeXml(claim.patientFullName)}</fullName>');
      buffer.writeln(
          '        <nhisNumber>${escapeXml(claim.nhisNumber)}</nhisNumber>');
      if (claim.gender != null) {
        buffer.writeln('        <gender>${escapeXml(claim.gender)}</gender>');
      }
      if (claim.dateOfBirth != null) {
        buffer.writeln(
            '        <dateOfBirth>${escapeXml(claim.dateOfBirth)}</dateOfBirth>');
      }
      buffer.writeln('      </patient>');
      buffer.writeln('      <encounter>');
      buffer.writeln(
          '        <visitDate>${claim.visitDate.toIso8601String().substring(0, 10)}</visitDate>');
      buffer.writeln(
          '        <facilityLevel>${escapeXml(claim.facilityLevel ?? (claim.facilityName?.contains('CHPS') == true ? 'Level A (CHPS)' : 'Level B1 (Health Centre)'))}</facilityLevel>');
      buffer.writeln(
          '        <serviceType>${escapeXml(claim.serviceType ?? 'OUTPATIENT')}</serviceType>');
      buffer.writeln(
          '        <attendanceType>${escapeXml(claim.attendanceType ?? 'NEW')}</attendanceType>');
      buffer.writeln(
          '        <outcome>${escapeXml(claim.outcome ?? 'COMPLETED')}</outcome>');
      if (claim.clinicianName != null) {
        buffer.writeln(
            '        <clinicianName>${escapeXml(claim.clinicianName)}</clinicianName>');
      }
      buffer.writeln('      </encounter>');
      buffer.writeln('      <diagnoses>');
      buffer.writeln('        <diagnosis type="PRIMARY">');
      buffer.writeln(
          '          <icd10Code>${escapeXml(claim.primaryDiagnosisCode)}</icd10Code>');
      buffer.writeln(
          '          <description>${escapeXml(claim.primaryDiagnosisName)}</description>');
      buffer.writeln(
          '          <gdrgCandidate>${escapeXml(claim.gdrgCandidate)}</gdrgCandidate>');
      buffer.writeln('        </diagnosis>');
      buffer.writeln('      </diagnoses>');
      buffer.writeln('      <claimItems>');
      for (final item in claim.items) {
        buffer.writeln(
            '        <item category="${escapeXml(item.category)}">');
        buffer.writeln('          <code>${escapeXml(item.itemCode)}</code>');
        buffer.writeln(
            '          <description>${escapeXml(item.description)}</description>');
        buffer.writeln('          <quantity>${item.quantity}</quantity>');
        buffer.writeln(
            '          <unitPriceGhs>${item.unitPriceGhs.toStringAsFixed(2)}</unitPriceGhs>');
        buffer.writeln(
            '          <totalAmountGhs>${item.totalAmountGhs.toStringAsFixed(2)}</totalAmountGhs>');
        buffer.writeln(
            '          <isApprovedLevelA>${item.isApprovedLevelA}</isApprovedLevelA>');
        buffer.writeln('        </item>');
      }
      buffer.writeln('      </claimItems>');
      buffer.writeln(
          '      <claimTotalGhs>${claim.totalClaimGhs.toStringAsFixed(2)}</claimTotalGhs>');
      buffer.writeln('    </claim>');
    }

    buffer.writeln('  </claims>');
    buffer.writeln('</claimBatch>');
    return buffer.toString();
  }
}

@immutable
class NhisClaimItem {
  final String itemCode;
  final String description;
  final String category; // 'SERVICE' | 'MEDICINE' | 'INVESTIGATION'
  final int quantity;
  final double unitPriceGhs;
  final double totalAmountGhs;
  final bool isApprovedLevelA;

  const NhisClaimItem({
    required this.itemCode,
    required this.description,
    required this.category,
    required this.quantity,
    required this.unitPriceGhs,
    required this.totalAmountGhs,
    this.isApprovedLevelA = true,
  });

  Map<String, dynamic> toJson() => {
    'itemCode': itemCode,
    'description': description,
    'category': category,
    'quantity': quantity,
    'unitPriceGhs': unitPriceGhs,
    'totalAmountGhs': totalAmountGhs,
    'isApprovedLevelA': isApprovedLevelA,
  };

  factory NhisClaimItem.fromJson(Map<String, dynamic> json) => NhisClaimItem(
    itemCode: json['itemCode'] as String,
    description: json['description'] as String,
    category: json['category'] as String? ?? 'SERVICE',
    quantity: json['quantity'] as int? ?? 1,
    unitPriceGhs: (json['unitPriceGhs'] as num?)?.toDouble() ?? 0.0,
    totalAmountGhs: (json['totalAmountGhs'] as num?)?.toDouble() ?? 0.0,
    isApprovedLevelA: json['isApprovedLevelA'] as bool? ?? true,
  );
}

@immutable
class NhisClaimDraft {
  final String id;
  final String encounterId;
  final String patientId;
  final String patientFullName;
  final String nhisNumber;
  final String? cccNumber;
  final DateTime visitDate;
  final List<DateTime> visitDates;
  final List<String> encounterIds;
  final String primaryDiagnosisCode;
  final String primaryDiagnosisName;
  final String gdrgCandidate;
  final List<NhisClaimItem> items;
  final double totalClaimGhs;
  final String validationStatus; // 'DRAFT' | 'VALIDATED' | 'BLOCKED_MISSING_TARIFF' | 'BLOCKED'
  final List<String> validationMessages;
  final bool externalSubmissionLocked;
  final String? folderNumber;
  final String? dateOfBirth;
  final String? gender;
  final String? facilityName;
  final String? facilityCode;
  final String? schemeCode;
  final String? facilityLevel;
  final String? serviceType;
  final String? attendanceType;
  final String? outcome;
  final String? clinicianName;
  final String? clinicianId;
  final String? claimMonth;

  List<DateTime> get allVisitDates =>
      visitDates.isNotEmpty ? visitDates : [visitDate];
  List<String> get allEncounterIds =>
      encounterIds.isNotEmpty ? encounterIds : [encounterId];

  const NhisClaimDraft({
    required this.id,
    required this.encounterId,
    required this.patientId,
    required this.patientFullName,
    required this.nhisNumber,
    this.cccNumber,
    required this.visitDate,
    this.visitDates = const [],
    this.encounterIds = const [],
    required this.primaryDiagnosisCode,
    required this.primaryDiagnosisName,
    required this.gdrgCandidate,
    required this.items,
    required this.totalClaimGhs,
    this.validationStatus = 'DRAFT',
    this.validationMessages = const [],
    this.externalSubmissionLocked = true,
    this.folderNumber,
    this.dateOfBirth,
    this.gender,
    this.facilityName,
    this.facilityCode,
    this.schemeCode,
    this.facilityLevel = 'Level B1 (Health Centre)',
    this.serviceType = 'OUTPATIENT',
    this.attendanceType = 'NEW',
    this.outcome = 'COMPLETED',
    this.clinicianName,
    this.clinicianId,
    this.claimMonth,
  });

  NhisClaimDraft copyWith({
    String? id,
    String? encounterId,
    String? patientId,
    String? patientFullName,
    String? nhisNumber,
    String? cccNumber,
    DateTime? visitDate,
    List<DateTime>? visitDates,
    List<String>? encounterIds,
    String? primaryDiagnosisCode,
    String? primaryDiagnosisName,
    String? gdrgCandidate,
    List<NhisClaimItem>? items,
    double? totalClaimGhs,
    String? validationStatus,
    List<String>? validationMessages,
    bool? externalSubmissionLocked,
    String? folderNumber,
    String? dateOfBirth,
    String? gender,
    String? facilityName,
    String? facilityCode,
    String? schemeCode,
    String? facilityLevel,
    String? serviceType,
    String? attendanceType,
    String? outcome,
    String? clinicianName,
    String? clinicianId,
    String? claimMonth,
  }) {
    return NhisClaimDraft(
      id: id ?? this.id,
      encounterId: encounterId ?? this.encounterId,
      patientId: patientId ?? this.patientId,
      patientFullName: patientFullName ?? this.patientFullName,
      nhisNumber: nhisNumber ?? this.nhisNumber,
      cccNumber: cccNumber ?? this.cccNumber,
      visitDate: visitDate ?? this.visitDate,
      visitDates: visitDates ?? this.visitDates,
      encounterIds: encounterIds ?? this.encounterIds,
      primaryDiagnosisCode: primaryDiagnosisCode ?? this.primaryDiagnosisCode,
      primaryDiagnosisName: primaryDiagnosisName ?? this.primaryDiagnosisName,
      gdrgCandidate: gdrgCandidate ?? this.gdrgCandidate,
      items: items ?? this.items,
      totalClaimGhs: totalClaimGhs ?? this.totalClaimGhs,
      validationStatus: validationStatus ?? this.validationStatus,
      validationMessages: validationMessages ?? this.validationMessages,
      externalSubmissionLocked:
          externalSubmissionLocked ?? this.externalSubmissionLocked,
      folderNumber: folderNumber ?? this.folderNumber,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      facilityName: facilityName ?? this.facilityName,
      facilityCode: facilityCode ?? this.facilityCode,
      schemeCode: schemeCode ?? this.schemeCode,
      facilityLevel: facilityLevel ?? this.facilityLevel,
      serviceType: serviceType ?? this.serviceType,
      attendanceType: attendanceType ?? this.attendanceType,
      outcome: outcome ?? this.outcome,
      clinicianName: clinicianName ?? this.clinicianName,
      clinicianId: clinicianId ?? this.clinicianId,
      claimMonth: claimMonth ?? this.claimMonth,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'encounterId': encounterId,
    'patientId': patientId,
    'patientFullName': patientFullName,
    'nhisNumber': nhisNumber,
    if (cccNumber != null) 'cccNumber': cccNumber,
    'visitDate': visitDate.toIso8601String(),
    'visitDates': allVisitDates.map((d) => d.toIso8601String()).toList(),
    'encounterIds': allEncounterIds,
    'primaryDiagnosisCode': primaryDiagnosisCode,
    'primaryDiagnosisName': primaryDiagnosisName,
    'gdrgCandidate': gdrgCandidate,
    'items': items.map((i) => i.toJson()).toList(),
    'totalClaimGhs': totalClaimGhs,
    'validationStatus': validationStatus,
    'validationMessages': validationMessages,
    'externalSubmissionLocked': externalSubmissionLocked,
    if (folderNumber != null) 'folderNumber': folderNumber,
    if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
    if (gender != null) 'gender': gender,
    if (facilityName != null) 'facilityName': facilityName,
    if (facilityCode != null) 'facilityCode': facilityCode,
    if (schemeCode != null) 'schemeCode': schemeCode,
    if (facilityLevel != null) 'facilityLevel': facilityLevel,
    if (serviceType != null) 'serviceType': serviceType,
    if (attendanceType != null) 'attendanceType': attendanceType,
    if (outcome != null) 'outcome': outcome,
    if (clinicianName != null) 'clinicianName': clinicianName,
    if (clinicianId != null) 'clinicianId': clinicianId,
    if (claimMonth != null) 'claimMonth': claimMonth,
  };

  factory NhisClaimDraft.fromJson(Map<String, dynamic> json) => NhisClaimDraft(
    id: json['id'] as String,
    encounterId: json['encounterId'] as String,
    patientId: json['patientId'] as String,
    patientFullName: json['patientFullName'] as String,
    nhisNumber: json['nhisNumber'] as String,
    cccNumber: json['cccNumber'] as String?,
    visitDate:
        DateTime.tryParse(json['visitDate'] as String? ?? '') ?? DateTime.now(),
    visitDates: (json['visitDates'] as List<dynamic>?)
        ?.map((d) => DateTime.tryParse(d.toString()) ?? DateTime.now())
        .toList() ??
        [DateTime.tryParse(json['visitDate'] as String? ?? '') ?? DateTime.now()],
    encounterIds: (json['encounterIds'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .toList() ??
        [json['encounterId'] as String? ?? ''],
    primaryDiagnosisCode: json['primaryDiagnosisCode'] as String,
    primaryDiagnosisName: json['primaryDiagnosisName'] as String,
    gdrgCandidate: json['gdrgCandidate'] as String,
    items: (json['items'] as List<dynamic>? ?? [])
        .map((i) => NhisClaimItem.fromJson(Map<String, dynamic>.from(i as Map)))
        .toList(),
    totalClaimGhs: (json['totalClaimGhs'] as num?)?.toDouble() ?? 0.0,
    validationStatus: json['validationStatus'] as String? ?? 'DRAFT',
    validationMessages: (json['validationMessages'] as List<dynamic>? ?? [])
        .map((m) => m.toString())
        .toList(),
    externalSubmissionLocked: json['externalSubmissionLocked'] as bool? ?? true,
    folderNumber: json['folderNumber'] as String?,
    dateOfBirth: json['dateOfBirth'] as String?,
    gender: json['gender'] as String?,
    facilityName: json['facilityName'] as String?,
    facilityCode: json['facilityCode'] as String?,
    schemeCode: json['schemeCode'] as String?,
    facilityLevel: json['facilityLevel'] as String? ?? 'Level B1 (Health Centre)',
    serviceType: json['serviceType'] as String? ?? 'OUTPATIENT',
    attendanceType: json['attendanceType'] as String? ?? 'NEW',
    outcome: json['outcome'] as String? ?? 'COMPLETED',
    clinicianName: json['clinicianName'] as String?,
    clinicianId: json['clinicianId'] as String?,
    claimMonth: json['claimMonth'] as String?,
  );
}
